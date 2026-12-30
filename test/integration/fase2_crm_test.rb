# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Fase 2, respostas 8 a 11: retornos, classificação, reativação de simulações e metas.
class Fase2CrmTest < ActionDispatch::IntegrationTest
  include SimpliGraph
  include Devise::Test::IntegrationHelpers

  def cpf_aleatorio
    base = Array.new(9) { rand(10) }
    2.times { base << (((base.each_with_index.sum { |d, i| d * (base.size + 1 - i) } * 10) % 11) % 10) }
    base.join
  end

  def pessoa(nome, tipo_codigo: 'usuario', **extra)
    User.create!({ email: "#{nome.parameterize}#{SecureRandom.hex(2)}@teste.com", password: 'Senha@12345', nome_completo: nome,
                   cpf: cpf_aleatorio, telefone: '(69) 98888-0000', e_empresa: empresa, must_change_password: false, vende: true,
                   g_tipo_usuario: GTipoUsuario.find_or_create_by!(codigo: tipo_codigo) { |t| t.descricao = tipo_codigo.upcase },
                   g_status_user: GStatusUser.find_or_create_by!(codigo: 'ativo') { |s| s.descricao = 'Ativo' } }.merge(extra))
  end

  def carlos = @carlos ||= pessoa('Carlos Vende')
  def juliana = @juliana ||= pessoa('Juliana Vende')
  def operador = @operador ||= pessoa('Ana Opera', opera: true)
  def gerente = @gerente ||= pessoa('Gerente Crm', tipo_codigo: 'gerente')

  def simulacao(vendedor = carlos, status: 'respondida', orgao_codigo: 'gov_ro')
    r = Solicitacoes::Abrir.call(usuario: vendedor, cpf: cpf_aleatorio, nome: 'CLIENTE CRM TESTE',
                                 atributos: { tipo: 'simulacao', g_orgao_id: orgao(orgao_codigo).id,
                                              vinculos_attributes: { '0' => { identificador: '300157349' } } })
    assert r.ok?, r.erro
    r.registro.tap { |s| s.update_columns(status: status) }
  end

  test 'resposta 8: vendedor agenda, reagenda e conclui; tudo no histórico' do
    s = simulacao
    sign_in carlos
    post e_solicitacao_retornos_path(s), params: { agendado_para: 1.day.from_now.strftime('%Y-%m-%dT09:00'), assunto: 'Ligar de novo' }
    r = s.retornos.reload.last
    assert_equal carlos, r.responsavel
    patch retorno_path(r), params: { acao: 'reagendar', agendado_para: 2.days.from_now.strftime('%Y-%m-%dT10:00') }
    assert_equal 10, r.reload.agendado_para.hour
    patch retorno_path(r), params: { acao: 'concluir', resultado: 'Cliente pediu mais prazo' }
    assert_equal 'concluido', r.reload.status
    textos = s.historicos.reload.map(&:descricao).join(' | ')
    assert_match 'Retorno agendado', textos
    assert_match 'Retorno reagendado', textos
    assert_match 'Retorno feito: Ligar de novo — Cliente pediu mais prazo', textos
    patch retorno_path(r), params: { acao: 'cancelar' }
    assert_equal 'concluido', r.reload.status, 'encerrado não muda mais'
  end

  test 'resposta 8: data no passado não agenda; operador só vê os seus; gerente vê todos' do
    s = simulacao
    sign_in carlos
    post e_solicitacao_retornos_path(s), params: { agendado_para: 2.days.ago.strftime('%Y-%m-%dT09:00'), assunto: 'Atrasado' }
    assert_empty s.retornos.reload
    ok = Retornos::Agendar.call(usuario: carlos, solicitacao: s, agendado_para: 1.hour.from_now, assunto: 'Retorno do Carlos')
    assert ok.ok?
    negado = Retornos::Agendar.call(usuario: juliana, solicitacao: s, agendado_para: 1.hour.from_now, assunto: 'Não é dela')
    assert_not negado.ok?
    assert_not_includes ERetorno.visiveis_para(operador), ok.registro
    assert_includes ERetorno.visiveis_para(gerente), ok.registro
    assert_not Retornos::Atualizar.call(usuario: operador, retorno: ok.registro, acao: 'concluir').ok?
  end

  test 'resposta 8: lembrete na Home e no menu para o responsável' do
    s = simulacao
    r = Retornos::Agendar.call(usuario: carlos, solicitacao: s, agendado_para: 1.hour.from_now, assunto: 'Lembrar o Carlos').registro
    r.update_columns(agendado_para: 1.day.ago)
    sign_in carlos
    get e_solicitacoes_path
    assert_includes response.body, 'Retornos para hoje'
    assert_includes response.body, 'Lembrar o Carlos'
    get avisos_e_solicitacoes_path(inicio: 1)
    assert_equal 1, response.parsed_body['contadores']['retornos']
    sign_in juliana
    get e_solicitacoes_path
    assert_not_includes response.body, 'Lembrar o Carlos'
  end

  test 'resposta 10: classificação independe do status e registra contato' do
    s = simulacao
    sign_in carlos
    patch classificar_e_solicitacao_path(s), params: { classificacao: 'aguardando_cliente' }
    assert_equal 'aguardando_cliente', s.reload.classificacao
    assert_equal 'respondida', s.status
    patch classificar_e_solicitacao_path(s), params: { classificacao: 'inventada' }
    assert_equal 'aguardando_cliente', s.reload.classificacao
    patch classificar_e_solicitacao_path(s), params: { classificacao: '', contato: 'Ligou e pediu para esperar' }
    assert_nil s.reload.classificacao
    textos = s.historicos.reload.map(&:descricao).join(' | ')
    assert_match 'Contato com o cliente: Ligou e pediu para esperar', textos
    assert_match 'Aguardando cliente → sem classificação', textos
    sign_in juliana
    patch classificar_e_solicitacao_path(s), params: { classificacao: 'sem_interesse' }
    assert_nil s.reload.classificacao, 'quem não é dono não classifica'
  end

  test 'resposta 9: reativação lista só simulação parada, com filtros e dados reaproveitados' do
    parada = simulacao
    aberta = simulacao(status: 'aguardando')
    sem_interesse = simulacao.tap { |x| x.update_columns(classificacao: 'sem_interesse') }
    virou = simulacao
    Solicitacoes::Abrir.call(usuario: carlos, cpf: virou.e_cliente.cpf, nome: 'X',
                             atributos: { tipo: 'digitacao', g_orgao_id: orgao('gov_ro').id, origem_id: virou.id,
                                          operacoes_attributes: { '0' => { g_banco_id: GBanco.find_or_create_by!(codigo: '707') { |b| b.nome_fantasia = 'Daycoval' }.id, g_tipo_operacao_id: tipo_operacao.id, prazo: 96, valor_parcela: '300,00' } } })
    da_juliana = simulacao(juliana)

    lista = Solicitacoes::Reativaveis.call(usuario: carlos).to_a
    assert_includes lista, parada
    assert_not_includes lista, aberta
    assert_not_includes lista, sem_interesse
    assert_not_includes lista, virou
    assert_not_includes lista, da_juliana, 'vendedor vê só a carteira dele'
    assert_includes Solicitacoes::Reativaveis.call(usuario: carlos, filtros: { classificacao: 'todas' }).to_a, sem_interesse
    assert_includes Solicitacoes::Reativaveis.call(usuario: gerente, filtros: { vendedor_id: juliana.id }).to_a, da_juliana
    assert_empty Solicitacoes::Reativaveis.call(usuario: carlos, filtros: { g_orgao_id: orgao('inss').id }).to_a

    sign_in carlos
    get reativacao_path
    assert_response :success
    assert_includes response.body, 'Nova simulação'
    get new_e_solicitacao_path(cpf: parada.e_cliente.cpf, tipo: 'simulacao', reativar: parada.id)
    assert_includes response.body, "Nova simulação a partir da ##{parada.numero}"
    assert_includes response.body, '300157349'
  end

  test 'resposta 11: metas por corretor e empresa pelo valor liberado pago' do
    pago = GStatusContrato.find_or_create_by!(codigo: 'pago') { |x| x.descricao = 'Pago' }
    cli = cliente
    EContrato.create!(contrato_attrs(cli).merge(e_empresa_id: empresa.id, user: carlos, numero_contrato: 'M1', valor_total: '10.000,00', g_status_contrato: pago, data_pagamento: Date.current))
    EContrato.create!(contrato_attrs(cli).merge(e_empresa_id: empresa.id, user: gerente, numero_contrato: 'M2', valor_total: '4.000,00', g_status_contrato: pago, data_pagamento: Date.current))
    EContrato.create!(contrato_attrs(cli).merge(e_empresa_id: empresa.id, user: carlos, numero_contrato: 'M3', valor_total: '9.000,00', g_status_contrato: pago, data_pagamento: Date.current - 40))
    sign_in gerente
    post definir_e_metas_path(mes: Date.current.strftime('%Y-%m')), params: { metas: { carlos.id => '20.000,00', 'empresa' => '' } }
    painel = Metas::Painel.call(empresa_id: empresa.id)
    linha = painel[:linhas].find { |l| l[:user] == carlos }
    assert_equal BigDecimal('10000'), linha[:realizado]
    assert_equal BigDecimal('50'), linha[:percentual]
    assert_equal BigDecimal('4000'), painel[:linhas].find { |l| l[:user] == gerente }[:realizado], 'produção do gerente conta'
    assert_equal BigDecimal('14000'), painel[:empresa][:realizado]
    assert_equal BigDecimal('20000'), painel[:empresa][:meta], 'sem meta da empresa, vale a soma'
    post definir_e_metas_path(mes: Date.current.strftime('%Y-%m')), params: { metas: { carlos.id => '', 'empresa' => '50.000,00' } }
    assert_equal 1, EMeta.where(e_empresa_id: empresa.id).count
    get e_metas_path
    assert_response :success
    assert_includes response.body, 'R$ 14.000,00'
    sign_in carlos
    get e_metas_path
    assert_response :redirect
  end
end
