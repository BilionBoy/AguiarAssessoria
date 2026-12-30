# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# ADR-001 (Dossiê v1.0): central de solicitações, testes T01–T06 e T09 pelo caminho real (HTTP).
class CentralSolicitacoesTest < ActionDispatch::IntegrationTest
  include SimpliGraph
  include Devise::Test::IntegrationHelpers

  def cpf_aleatorio
    base = Array.new(9) { rand(10) }
    2.times { base << (((base.each_with_index.sum { |d, i| d * (base.size + 1 - i) } * 10) % 11) % 10) }
    base.join
  end

  def pessoa(nome, opera: false, vende: true)
    User.create!(
      email: "#{nome.parameterize}#{SecureRandom.hex(2)}@teste.com", password: 'Senha@12345', nome_completo: nome,
      cpf: cpf_aleatorio, telefone: '(69) 98888-0000', e_empresa: empresa, must_change_password: false, opera: opera, vende: vende,
      g_tipo_usuario: GTipoUsuario.find_or_create_by!(codigo: 'usuario') { |t| t.descricao = 'Usuário' },
      g_status_user: GStatusUser.find_or_create_by!(codigo: 'ativo') { |s| s.descricao = 'Ativo' }
    )
  end

  def banco(codigo, nome) = GBanco.find_or_create_by!(codigo: codigo) { |b| b.nome_fantasia = nome }

  def abrir(usuario, cpf: CPF_VALIDO, nome: 'EDILSA TESTE', orgao_codigo: 'gov_ro', **extra)
    atributos = { tipo: 'simulacao', g_orgao_id: orgao(orgao_codigo).id,
                  vinculos_attributes: { '0' => { identificador: '300157349', margem_disponivel: 'R$ 412,30' } } }.merge(extra)
    resultado = Solicitacoes::Abrir.call(usuario: usuario, cpf: cpf, nome: nome, atributos: atributos)
    assert resultado.ok?, resultado.erro
    resultado.registro
  end

  def digitacao(usuario, origem: nil, bancos: [banco('707', 'Daycoval'), banco('121', 'Agibank')])
    operacoes = bancos.each_with_index.to_h do |b, i|
      [i.to_s, { g_banco_id: b.id, g_tipo_operacao_id: tipo_operacao.id, prazo: 96, valor_parcela: 'R$ 300,00' }]
    end
    resultado = Solicitacoes::Abrir.call(usuario: usuario, cpf: CPF_VALIDO, nome: 'EDILSA TESTE',
                                         atributos: { tipo: 'digitacao', g_orgao_id: orgao('gov_ro').id,
                                                      origem_id: origem&.id, operacoes_attributes: operacoes })
    assert resultado.ok?, resultado.erro
    resultado.registro
  end

  def status_contrato(codigo, descricao) = GStatusContrato.find_or_create_by!(codigo: codigo) { |s| s.descricao = descricao }

  test 'T01: mesmo CPF com dois vendedores vira um cadastro só e um não vê o pedido do outro' do
    carlos = pessoa('Carlos Teste')
    juliana = pessoa('Juliana Teste')
    do_carlos = abrir(carlos)
    da_juliana = abrir(juliana)
    assert_equal do_carlos.e_cliente_id, da_juliana.e_cliente_id
    assert_equal 1, ECliente.where(cpf: DocumentoPessoal.digitos(CPF_VALIDO)).count

    sign_in carlos
    get e_solicitacao_path(da_juliana)
    assert_redirected_to e_solicitacoes_path
    get pdf_e_solicitacao_path(da_juliana)
    assert_redirected_to e_solicitacoes_path
    get e_solicitacoes_path
    assert_includes response.body, "##{do_carlos.numero}"
    assert_not_includes response.body, "##{da_juliana.numero}"
  end

  test 'T02: CPF novo simula só com nome e CPF; campos mudam por convênio; INSS aceita vários benefícios' do
    vendedor = pessoa('Carlos Teste')
    sign_in vendedor
    post e_solicitacoes_path, params: {
      cpf: '390.533.447-05', nome: 'Maria Nova',
      e_solicitacao: { tipo: 'simulacao', g_orgao_id: orgao('inss').id, vinculos_attributes: {
        '0' => { identificador: '1234567890', especie: '41', margem_disponivel: 'R$ 150,00' },
        '1' => { identificador: '9876543210', especie: '21', margem_disponivel: '-R$ 20,00' }
      } }
    }
    s = ESolicitacao.order(:id).last
    assert_redirected_to e_solicitacao_path(s)
    assert_equal 'MARIA NOVA', s.e_cliente.nome_completo
    assert_equal 2, s.vinculos.count
    assert_equal BigDecimal('-20'), s.vinculos.find_by(identificador: '9876543210').margem_disponivel

    post e_solicitacoes_path, params: { cpf: '390.533.447-05', e_solicitacao: { tipo: 'simulacao', g_orgao_id: orgao('gov_ro').id } }
    assert_response :unprocessable_entity
    assert_includes response.body, 'Matrícula'

    post e_solicitacoes_path, params: { cpf: '111.111.111-11', nome: 'X', e_solicitacao: { tipo: 'simulacao', g_orgao_id: orgao('gov_ro').id } }
    assert_response :unprocessable_entity
  end

  test 'T03: dois operadores assumem juntos e só um leva; presencial vem antes de digitação e de simulação' do
    vendedor = pessoa('Carlos Teste')
    ana = pessoa('Ana Teste', opera: true)
    bia = pessoa('Bia Teste', opera: true)
    simulacao = abrir(vendedor)
    dig = digitacao(vendedor)
    presencial = abrir(vendedor, presencial: true)

    fila = ESolicitacao.abertas.na_ordem_da_fila.to_a
    assert_equal [presencial, dig, simulacao], fila

    copia = ESolicitacao.find(presencial.id)
    assert Solicitacoes::Assumir.call(presencial, ana).ok?
    segunda = Solicitacoes::Assumir.call(copia, bia)
    assert_not segunda.ok?
    assert_match 'Ana', segunda.erro
    assert_equal ana, presencial.reload.operador
  end

  test 'T04: correção volta no mesmo pedido, a operação irmã segue e o vendedor é avisado' do
    vendedor = pessoa('Carlos Teste')
    ana = pessoa('Ana Teste', opera: true)
    dig = digitacao(vendedor)
    Solicitacoes::Assumir.call(dig, ana)
    op1, op2 = dig.operacoes.order(:id).to_a
    marca = EHistorico.maximum(:id)

    sign_in ana
    post e_solicitacao_e_pendencias_path(dig), params: { pendencia: { motivo: 'documento', detalhe: 'RG ilegível', e_operacao_id: op1.id } }
    assert_redirected_to e_solicitacao_path(dig)
    assert_equal 'com_pendencia', op1.reload.status
    assert_equal 'aguardando', op2.reload.status

    avisos = Solicitacoes::Avisos.call(vendedor, desde: marca)
    assert_includes avisos[:eventos].map { |e| e[:acao] }, 'pediu_correcao'
    assert_includes avisos[:alterados], dig.id

    sign_in vendedor
    pendencia = dig.pendencias.last
    patch responder_e_pendencia_path(pendencia), params: { correcao: { retorno: 'Mandei o RG novo' } }
    assert_equal 'aguardando', op1.reload.status
    assert_equal 'respondida', pendencia.reload.status
    assert_operator dig.historicos.count, :>=, 4
  end

  test 'T05: simulação → oferta → digitação com duas operações → dois contratos, corretor preservado' do
    carlos = pessoa('Carlos Teste')
    ana = pessoa('Ana Teste', opera: true)
    sim = abrir(carlos)
    Solicitacoes::Assumir.call(sim, ana)
    resposta = Solicitacoes::Responder.call(sim, ana, resposta: 'Duas opções', ofertas: [
      { 'g_banco_id' => banco('707', 'Daycoval').id, 'g_tipo_operacao_id' => tipo_operacao.id, 'prazo' => '96', 'valor_parcela' => 'R$ 321,50', 'valor_liberado' => 'R$ 12.500,00' }
    ])
    assert resposta.ok?, resposta.erro
    assert_equal 'respondida', sim.reload.status

    dig = digitacao(ana, origem: sim)
    assert_equal carlos, dig.vendedor
    Solicitacoes::Assumir.call(dig, ana)
    sign_in ana
    em_analise = status_contrato('em_analise', 'Em análise')
    dig.operacoes.order(:id).each_with_index do |op, i|
      patch digitar_e_operacao_path(op), params: { digitacao: { numero_contrato: "PROP-#{i}", g_status_contrato_id: em_analise.id,
                                                                quantidade_parcelas: '96', valor_parcela: 'R$ 300,00', valor_total: 'R$ 9.000,00' } }
      assert_redirected_to e_solicitacao_path(dig)
    end
    contratos = EContrato.where(numero_contrato: %w[PROP-0 PROP-1])
    assert_equal 2, contratos.count
    assert(contratos.all? { |c| c.user == carlos && c.digitador == ana && c.data_pagamento.nil? })
    assert_equal 'digitada', dig.reload.status
    assert_equal 1, ECliente.count
  end

  test 'T06: proposta sem pagamento nem comissão; Pago exige data; contrato antigo continua valendo' do
    em_analise = status_contrato('em_analise', 'Em análise')
    pago = status_contrato('pago', 'Pago')
    contrato = EContrato.new(contrato_attrs(cliente).merge(user: admin, e_empresa: empresa, g_status_contrato_id: em_analise.id, data_pagamento: nil))
    assert contrato.save, contrato.errors.full_messages.to_sentence

    contrato.g_status_contrato = pago
    assert_not contrato.valid?
    assert_includes contrato.errors[:data_pagamento], 'é obrigatória quando o status é Pago'

    resultado = Contratos::AtualizarStatus.call(contrato: contrato.reload, usuario: admin, dados: { g_status_contrato_id: pago.id })
    assert_not resultado.ok?
    resultado = Contratos::AtualizarStatus.call(contrato: contrato.reload, usuario: admin, dados: { g_status_contrato_id: pago.id, data_pagamento: '2026-12-18' })
    assert resultado.ok?, resultado.erro
    assert_includes EContrato.pagos, contrato
  end

  test 'T09: vendedor fica só na central; quem opera vê a fila; mudar a função vale na hora' do
    irma = pessoa('Ana Teste')
    sign_in irma
    get fila_e_solicitacoes_path
    assert_redirected_to e_solicitacoes_path
    get e_contratos_path
    assert_redirected_to e_solicitacoes_path

    irma.update!(opera: true)
    get fila_e_solicitacoes_path
    assert_response :success
    get e_contratos_path
    assert_response :success

    get root_path
    assert_includes response.body, 'Fila de atendimento'
    assert_not_includes response.body, 'Comissão recebida no mês'
    assert_not_includes response.body, 'Valor dos Contratos Pagos'
    get e_metas_path
    assert_redirected_to root_path
    get e_empresas_path
    assert_redirected_to root_path
    get users_path
    assert_response :redirect

    sign_in admin
    get root_path
    assert_includes response.body, 'Comissão recebida no mês'
    get e_metas_path
    assert_response :success
  end

  test 'ficha abre num quadro Turbo e o PDF para o cliente esconde o CPF' do
    carlos = pessoa('Carlos Teste')
    ana = pessoa('Ana Teste', opera: true)
    sim = abrir(carlos)
    Solicitacoes::Assumir.call(sim, ana)
    Solicitacoes::Responder.call(sim, ana, resposta: '', ofertas: [
      { 'g_banco_id' => banco('707', 'Daycoval').id, 'g_tipo_operacao_id' => tipo_operacao.id, 'prazo' => '96', 'valor_parcela' => 'R$ 321,50', 'valor_liberado' => 'R$ 12.500,00' }
    ])
    sign_in carlos
    get e_solicitacao_path(sim)
    assert_match(/<turbo-frame[^>]*id="e_solicitacao_#{sim.id}"/, response.body)
    assert_includes response.body, 'Baixar PDF para o cliente'

    html = ApplicationController.render(template: 'e_solicitacoes/pdf', layout: false, assigns: { solicitacao: sim, ofertas: sim.ofertas })
    assert_includes html, '***.982.247-**'
    assert_not_includes html, '529.982.247-25'
    assert_includes html, 'R$ 12.500,00'
  end
  test 'revisão: quem só opera não mexe em tabelas de referência nem em tipos de usuário' do
    sign_in pessoa('Ana Teste', opera: true)
    tipo = GTipoUsuario.find_or_create_by!(codigo: 'usuario') { |t| t.descricao = 'Usuário' }
    patch g_tipo_usuario_path(tipo), params: { g_tipo_usuario: { codigo: 'gerente' } }
    assert_redirected_to root_path
    assert_equal 'usuario', tipo.reload.codigo
    get g_status_contratos_path
    assert_redirected_to root_path
  end

  test 'revisão: origem e oferta de outro vendedor são ignoradas' do
    carlos = pessoa('Carlos Teste')
    juliana = pessoa('Juliana Teste')
    ana = pessoa('Ana Teste', opera: true)
    da_juliana = abrir(juliana)
    Solicitacoes::Assumir.call(da_juliana, ana)
    Solicitacoes::Responder.call(da_juliana, ana, resposta: '', ofertas: [
      { 'g_banco_id' => banco('707', 'Daycoval').id, 'g_tipo_operacao_id' => tipo_operacao.id, 'prazo' => '96' }
    ])
    oferta = da_juliana.ofertas.first
    resultado = Solicitacoes::Abrir.call(usuario: carlos, cpf: CPF_VALIDO, atributos: {
      tipo: 'digitacao', g_orgao_id: orgao('gov_ro').id, origem_id: da_juliana.id,
      operacoes_attributes: { '0' => { e_oferta_id: oferta.id, g_banco_id: banco('707', 'Daycoval').id, g_tipo_operacao_id: tipo_operacao.id } }
    })
    assert resultado.ok?, resultado.erro
    assert_equal carlos, resultado.registro.vendedor
    assert_nil resultado.registro.origem_id
    assert_nil resultado.registro.operacoes.first.e_oferta_id
  end

  test 'revisão: proposta repetida no mesmo banco é recusada mesmo com letra diferente' do
    vendedor = pessoa('Carlos Teste')
    ana = pessoa('Ana Teste', opera: true)
    dig = digitacao(vendedor, bancos: [banco('707', 'Daycoval'), banco('707', 'Daycoval')])
    Solicitacoes::Assumir.call(dig, ana)
    op1, op2 = dig.operacoes.order(:id).to_a
    status_contrato('em_analise', 'Em análise')
    primeira = Operacoes::Digitar.call(operacao: op1, usuario: ana, dados: { numero_contrato: 'abc-1', valor_total: 'R$ 9.000,00' })
    assert primeira.ok?, primeira.erro
    segunda = Operacoes::Digitar.call(operacao: op2.reload, usuario: ana, dados: { numero_contrato: ' ABC-1 ', valor_total: 'R$ 9.000,00' })
    assert_not segunda.ok?
    assert_match 'Já existe', segunda.erro
    repetida = Operacoes::Digitar.call(operacao: op1.reload, usuario: ana, dados: { numero_contrato: 'abc-2', valor_total: 'R$ 9.000,00' })
    assert_not repetida.ok?
    assert_equal 1, EContrato.where(g_banco_id: op1.g_banco_id).count
  end

  test 'revisão: correção só por quem atende; resposta só do vendedor; cancelar fecha correções' do
    carlos = pessoa('Carlos Teste')
    ana = pessoa('Ana Teste', opera: true)
    bia = pessoa('Bia Teste', opera: true)
    sim = abrir(carlos)
    assert_not Pendencias::Abrir.call(solicitacao: sim, usuario: ana, motivo: 'documento').ok?
    Solicitacoes::Assumir.call(sim, ana)
    assert_not Pendencias::Abrir.call(solicitacao: sim.reload, usuario: bia, motivo: 'documento').ok?
    pendencia = Pendencias::Abrir.call(solicitacao: sim.reload, usuario: ana, motivo: 'documento').registro
    assert_not Pendencias::Responder.call(pendencia: pendencia, usuario: bia, retorno: 'feito').ok?

    assert Solicitacoes::Cancelar.call(sim.reload, ana, 'Cliente desistiu').ok?
    assert_equal 'cancelada', pendencia.reload.status
    assert_equal 0, Solicitacoes::Avisos.call(carlos, desde: 0)[:contadores][:correcoes]
    assert_not Pendencias::Responder.call(pendencia: pendencia, usuario: carlos, retorno: 'feito').ok?
  end
end
