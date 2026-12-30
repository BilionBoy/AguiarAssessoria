# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Fase 2, respostas 1 a 7 e 11: comissão por contrato, fechamento, estorno, adiantamento e metas.
class Fase2FinanceiroTest < ActionDispatch::IntegrationTest
  include SimpliGraph
  include Devise::Test::IntegrationHelpers

  def cpf_aleatorio
    base = Array.new(9) { rand(10) }
    2.times { base << (((base.each_with_index.sum { |d, i| d * (base.size + 1 - i) } * 10) % 11) % 10) }
    base.join
  end

  def tipo(codigo) = GTipoUsuario.find_or_create_by!(codigo: codigo) { |t| t.descricao = codigo.upcase }
  def status_contrato(codigo, descricao) = GStatusContrato.find_or_create_by!(codigo: codigo) { |s| s.descricao = descricao }

  def pessoa(nome, tipo_codigo: 'usuario', **extra)
    User.create!({ email: "#{nome.parameterize}#{SecureRandom.hex(2)}@teste.com", password: 'Senha@12345', nome_completo: nome,
                   cpf: cpf_aleatorio, telefone: '(69) 98888-0000', e_empresa: empresa, must_change_password: false,
                   vende: true, g_tipo_usuario: tipo(tipo_codigo),
                   g_status_user: GStatusUser.find_or_create_by!(codigo: 'ativo') { |s| s.descricao = 'Ativo' } }.merge(extra))
  end

  def corretor = @corretor ||= pessoa('Carlos Corretor')
  def gerente = @gerente ||= pessoa('Gerente Fin', tipo_codigo: 'gerente')
  def promotora = @promotora ||= GPromotora.create!(nome: "Credfranco #{SecureRandom.hex(2)}")

  def contrato(numero = SecureRandom.hex(3), **extra)
    @cli ||= cliente
    EContrato.create!(contrato_attrs(@cli).merge(e_empresa_id: empresa.id, user: corretor, numero_contrato: numero,
                                                  valor_total: 'R$ 5.000,00', g_promotora: promotora).merge(extra))
  end

  test 'resposta 1 e 3: corretor = promotora × repasse, arredonda só o final' do
    assert_equal BigDecimal('110.00'), Comissoes::Calcular.corretor(250, 44)
    assert_equal BigDecimal('127.50'), Comissoes::Calcular.corretor(250, 51)
    assert_equal BigDecimal('110.13'), Comissoes::Calcular.corretor(BigDecimal('110.125'), 100)
    assert_nil Comissoes::Calcular.taxa(10, 0), 'sem valor liberado não divide por zero'

    c = contrato(valor_comissao: 'R$ 250,00', percentual_repasse: '44')
    assert_equal BigDecimal('110'), c.comissao_corretor
    assert_equal BigDecimal('2.2'), c.taxa_efetiva
    assert_equal BigDecimal('5'), c.taxa_promotora
  end

  test 'resposta 1: comissão desconhecida aguarda, zero é zero, gerente não tem repasse' do
    aguardando = contrato(percentual_repasse: '44', valor_comissao: nil)
    assert aguardando.comissao_aguardando?
    assert_nil aguardando.comissao_corretor
    zero = contrato(percentual_repasse: '44', valor_comissao: '0')
    assert_equal 0, zero.comissao_corretor
    venda_do_gerente = contrato(user: gerente, valor_comissao: 'R$ 250,00', percentual_repasse: '44')
    assert venda_do_gerente.sem_repasse?
    assert_nil venda_do_gerente.comissao_corretor
  end

  test 'resposta 2: mudar o % antes de pagar fica no histórico' do
    c = contrato(valor_comissao: 'R$ 250,00', percentual_repasse: '44')
    c.alterado_por = gerente
    c.update!(percentual_repasse: '51')
    assert_equal BigDecimal('127.5'), c.comissao_corretor
    assert(c.historicos.any? { |h| h.descricao.include?('Repasse ao corretor: 44% → 51%') })
  end

  test 'permissão: só quem vê a comissão da promotora edita o valor dela' do
    operador = pessoa('Operador', opera: true)
    hibrida = pessoa('Irma', opera: true, ve_comissao_promotora: true)
    assert_not_includes EContrato.campos_editaveis(operador), :valor_comissao
    assert_includes EContrato.campos_editaveis(operador), :percentual_repasse
    assert_includes EContrato.campos_editaveis(hibrida), :valor_comissao
    assert_not_includes EContrato.campos_editaveis(gerente), :comissao_corretor
  end

  test 'resposta 6: fechamento só com comissão recebida, sem uso em dobro, trava depois de pago' do
    recebida = contrato(valor_comissao: 'R$ 250,00', percentual_repasse: '44', comissao_recebida_em: Date.current)
    contrato(valor_comissao: 'R$ 100,00', percentual_repasse: '44')
    assert_equal [recebida.id], EContrato.elegiveis_para_fechamento.where(user_id: corretor.id).pluck(:id)

    r = Fechamentos::Montar.call(usuario: gerente, corretor: corretor, contrato_ids: [recebida.id], movimentos: {})
    assert r.ok?, r.erro
    assert_equal BigDecimal('110'), r.registro.total_liquido
    dobro = Fechamentos::Montar.call(usuario: gerente, corretor: corretor, contrato_ids: [recebida.id], movimentos: {})
    assert_not dobro.ok?

    assert_not Fechamentos::ConfirmarPagamento.call(fechamento: r.registro, usuario: corretor, pago_em: Date.current).ok?
    pago = Fechamentos::ConfirmarPagamento.call(fechamento: r.registro, usuario: gerente, pago_em: Date.current)
    assert pago.ok?, pago.erro
    assert recebida.reload.repasse_pago?
    assert_not recebida.update(percentual_repasse: '60'), 'depois de pago o cálculo original não muda'
    assert_not Fechamentos::Descartar.call(fechamento: r.registro, usuario: gerente).ok?
  end

  test 'resposta 5: estorno só do que foi repassado, até o valor, e desconto parcial com saldo' do
    c = contrato(valor_comissao: 'R$ 250,00', percentual_repasse: '44', comissao_recebida_em: Date.current)
    antes = Movimentos::Lancar.call(usuario: gerente, dados: { user_id: corretor.id, tipo: 'estorno', e_contrato_id: c.id, valor: '10', data: Date.current })
    assert_not antes.ok?
    assert_match 'ainda não foi repassado', antes.erro

    f = Fechamentos::Montar.call(usuario: gerente, corretor: corretor, contrato_ids: [c.id], movimentos: {}).registro
    Fechamentos::ConfirmarPagamento.call(fechamento: f, usuario: gerente, pago_em: Date.current)
    demais = Movimentos::Lancar.call(usuario: gerente, dados: { user_id: corretor.id, tipo: 'estorno', e_contrato_id: c.id, valor: '200', data: Date.current })
    assert_not demais.ok?
    estorno = Movimentos::Lancar.call(usuario: gerente, dados: { user_id: corretor.id, tipo: 'estorno', e_contrato_id: c.id, valor: 'R$ 110,00', data: Date.current })
    assert estorno.ok?, estorno.erro
    assert_not Movimentos::Lancar.call(usuario: gerente, dados: { user_id: corretor.id, tipo: 'estorno', e_contrato_id: c.id, valor: '1', data: Date.current - 1 }).ok?, 'não estorna duas vezes'

    outra = contrato(valor_comissao: 'R$ 500,00', percentual_repasse: '50', comissao_recebida_em: Date.current)
    parcial = Fechamentos::Montar.call(usuario: gerente, corretor: corretor, contrato_ids: [outra.id], movimentos: { estorno.registro.id.to_s => '40' })
    assert parcial.ok?, parcial.erro
    assert_equal BigDecimal('210'), parcial.registro.total_liquido
    assert_equal BigDecimal('70'), estorno.registro.reload.saldo, 'o resto fica para depois'
  end

  test 'resposta 7: adiantamento sem contrato, sem repetir e sem deixar o líquido negativo' do
    adiant = Movimentos::Lancar.call(usuario: gerente, dados: { user_id: corretor.id, tipo: 'adiantamento', valor: '100', data: Date.current, observacao: 'vale' })
    assert adiant.ok?, adiant.erro
    assert_not Movimentos::Lancar.call(usuario: gerente, dados: { user_id: corretor.id, tipo: 'adiantamento', valor: '100', data: Date.current }).ok?
    c = contrato(valor_comissao: 'R$ 100,00', percentual_repasse: '50', comissao_recebida_em: Date.current)
    negativo = Fechamentos::Montar.call(usuario: gerente, corretor: corretor, contrato_ids: [c.id], movimentos: { adiant.registro.id => '100' })
    assert_not negativo.ok?
    assert EFechamento.where(user_id: corretor.id).none?, 'nada fica gravado quando recusa'
  end

  test 'telas: financeiro só para a gestão; corretor vê só o próprio extrato' do
    c = contrato(valor_comissao: 'R$ 250,00', percentual_repasse: '44', comissao_recebida_em: Date.current)
    sign_in corretor
    get financeiro_path
    assert_response :redirect
    get minhas_comissoes_path
    assert_response :success
    assert_includes response.body, c.numero_contrato
    assert_includes response.body, 'A receber'
    assert_not_includes response.body, 'R$ 250,00', 'corretor não vê a comissão da promotora'

    sign_out corretor
    sign_in gerente
    get financeiro_path
    assert_response :success
    assert_includes response.body, 'Carlos Corretor'
    get new_fechamento_path(corretor_id: corretor.id)
    assert_response :success
    post fechamentos_path, params: { corretor_id: corretor.id, contrato_ids: [c.id] }
    f = EFechamento.last
    assert_redirected_to fechamento_path(f)
    patch pagar_fechamento_path(f), params: { pago_em: Date.current.iso8601 }
    assert f.reload.pago?
    html = ApplicationController.render(template: 'fechamentos/pdf', layout: false, assigns: { fechamento: f, escala: 1 })
    assert_includes html, 'Demonstrativo de comissões'
    assert_includes html, 'R$ 110,00'
    assert_not_includes html, 'R$ 250,00', 'o demonstrativo não mostra a comissão da promotora'
    assert_not_includes html, '44', 'nem o % de repasse interno'
    get g_promotoras_path
    assert_response :success
    get new_lancamento_path
    assert_response :success
    get edit_e_contrato_path(c)
    assert_includes response.body, 'Corretor recebe'
  end

  test 'resposta 11: meta conta valor liberado pago, pela data de pagamento' do
    pago = status_contrato('pago', 'Pago')
    contrato(g_status_contrato: pago, data_pagamento: Date.current, valor_total: 'R$ 5.000,00')
    contrato(g_status_contrato: status_contrato('em_analise', 'Em análise'), data_pagamento: nil, valor_total: 'R$ 9.000,00')
    assert_equal BigDecimal('5000'), Metas::Realizado.call(empresa_id: empresa.id)
  end
end
