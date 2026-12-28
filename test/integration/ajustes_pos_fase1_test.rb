# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Dossiê de ajustes pós-Fase 1 (21/12): usuários, datas, numeração, pagamento, busca, contratos e exportação.
class AjustesPosFase1Test < ActionDispatch::IntegrationTest
  include SimpliGraph
  include Devise::Test::IntegrationHelpers

  def cpf_aleatorio
    base = Array.new(9) { rand(10) }
    2.times { base << (((base.each_with_index.sum { |d, i| d * (base.size + 1 - i) } * 10) % 11) % 10) }
    base.join
  end

  def tipo(codigo) = GTipoUsuario.find_or_create_by!(codigo: codigo) { |t| t.descricao = codigo.upcase }
  def status_user(codigo) = GStatusUser.find_or_create_by!(codigo: codigo) { |s| s.descricao = codigo.capitalize }
  def status_contrato(codigo, descricao) = GStatusContrato.find_or_create_by!(codigo: codigo) { |s| s.descricao = descricao }
  def banco(codigo, nome) = GBanco.find_or_create_by!(codigo: codigo) { |b| b.nome_fantasia = nome }

  def pessoa(nome, tipo_codigo: 'usuario', opera: false, vende: true, empresa_da_pessoa: empresa)
    User.create!(
      email: "#{nome.parameterize}#{SecureRandom.hex(2)}@teste.com", password: 'Senha@12345', nome_completo: nome,
      cpf: cpf_aleatorio, telefone: '(69) 98888-0000', e_empresa: empresa_da_pessoa, must_change_password: false,
      opera: opera, vende: vende, g_tipo_usuario: tipo(tipo_codigo), g_status_user: status_user('ativo')
    )
  end

  def outra_empresa
    @outra_empresa ||= EEmpresa.create!(nome_fantasia: 'Outra', razao_social: 'Outra LTDA', cnpj: cpf_aleatorio + '000',
                                        g_cidade: cidade('Porto Velho'), endereco: 'Rua 2', email: 'outra@teste.com')
  end

  def contrato(status: status_contrato('em_analise', 'Em análise'), **extra)
    @cli ||= cliente
    c = EContrato.create!(contrato_attrs(@cli).merge(e_empresa_id: empresa.id, user_id: admin.id,
                                                       g_status_contrato_id: status.id, data_pagamento: nil).merge(extra))
    c
  end

  # 01 | Usuários e permissões
  test '01: gerente vê o menu Usuários e cria um acesso da própria empresa' do
    gerente = pessoa('Gerente Teste', tipo_codigo: 'gerente')
    sign_in gerente
    get admin_index_path
    assert_includes response.body, 'Usuários'
    get users_path
    assert_response :success

    post users_path, params: { user: { nome_completo: 'Irma Teste', cpf: cpf_aleatorio, email: 'irma@teste.com', telefone: '(69) 90000-0000',
                                       g_tipo_usuario_id: tipo('usuario').id, e_empresa_id: outra_empresa.id,
                                       g_status_user_id: status_user('ativo').id, password: 'Senha@12345',
                                       password_confirmation: 'Senha@12345', opera: '1', vende: '1' } }
    assert_redirected_to users_path
    irma = User.find_by!(email: 'irma@teste.com')
    assert_equal empresa.id, irma.e_empresa_id, 'gerente só cria na própria empresa'
    assert irma.opera? && irma.vende?
    assert irma.must_change_password?
  end

  test '01: gerente não vira admin, não mexe em admin e não vê admin na lista' do
    gerente = pessoa('Gerente Teste', tipo_codigo: 'gerente')
    sign_in gerente
    get users_path
    assert_not_includes response.body, admin.email

    patch user_path(gerente), params: { user: { g_tipo_usuario_id: tipo('admin').id } }
    assert_equal 'gerente', gerente.reload.g_tipo_usuario.codigo

    patch alternar_status_user_path(admin)
    assert_redirected_to users_path
    assert admin.reload.ativo?
  end

  test '01: desativar no lugar de excluir; desativado não entra e o histórico fica' do
    status_user('inativo')
    vendedor = pessoa('Vendedor Teste')
    c = contrato(user_id: vendedor.id)
    sign_in admin
    patch alternar_status_user_path(vendedor)
    assert_equal 'inativo', vendedor.reload.g_status_user.codigo
    assert EContrato.exists?(c.id)
    assert_not vendedor.active_for_authentication?

    sign_out admin
    post user_session_path, params: { user: { email: vendedor.email, password: 'Senha@12345' } }
    follow_redirect!
    assert_includes response.body, 'Seu acesso está desativado'

    sign_in admin
    patch alternar_status_user_path(vendedor)
    assert vendedor.reload.ativo?
    begin
      delete user_path(vendedor)
    rescue ActionController::RoutingError
      nil
    end
    assert User.exists?(vendedor.id), 'não existe mais excluir usuário'
  end

  test '01: ninguém desativa o próprio acesso; vendedor não abre a tela de usuários' do
    sign_in admin
    patch alternar_status_user_path(admin)
    assert admin.reload.ativo?
    sign_out admin

    sign_in pessoa('So Vende')
    get users_path
    assert_response :redirect
    sign_in pessoa('Irma Opera', opera: true)
    get users_path
    assert_redirected_to root_path
  end

  # 02 | MAN-01: datas impossíveis
  test 'MAN-01: ano 20000 e nascimento no futuro são recusados' do
    c = (@cli ||= cliente)
    c.data_nascimento = Date.new(20_000, 1, 1)
    assert_not c.valid?
    assert c.errors[:data_nascimento].any?
    c.data_nascimento = Date.current + 1
    assert_not c.valid?
    c.data_nascimento = Date.new(1960, 5, 4)
    assert c.valid?, c.errors.full_messages.to_sentence

    k = contrato
    k.data_cadastro = Date.new(20_000, 1, 1)
    assert_not k.valid?
    k.data_cadastro = Date.current
    k.g_status_contrato = status_contrato('pago', 'Pago')
    k.data_pagamento = Date.current + 3
    assert_not k.valid?
    assert_includes k.errors[:data_pagamento].join, 'futura'
  end

  test 'MAN-01: pela tela de edição o ano 20000 não grava' do
    k = contrato
    sign_in admin
    patch e_contrato_path(k), params: { e_contrato: { data_cadastro: '20000-01-01' } }
    assert_response :unprocessable_entity
    assert_not_equal 20_000, k.reload.data_cadastro.year
  end

  # 02 | MAN-02: numeração das operações
  test 'MAN-02: a operação 2 continua sendo a 2 depois que a 1 é digitada' do
    vend = pessoa('Vendedor Teste')
    ops = { '0' => { g_banco_id: banco('707', 'Daycoval').id, g_tipo_operacao_id: tipo_operacao.id, prazo: 96 },
            '1' => { g_banco_id: banco('121', 'Agibank').id, g_tipo_operacao_id: tipo_operacao.id, prazo: 84 } }
    s = Solicitacoes::Abrir.call(usuario: vend, cpf: CPF_VALIDO, nome: 'EDILSA TESTE',
                                 atributos: { tipo: 'digitacao', g_orgao_id: orgao('gov_ro').id, operacoes_attributes: ops }).registro
    primeira, segunda = s.operacoes.to_a
    Solicitacoes::Assumir.call(s, admin)
    status_contrato('em_analise', 'Em análise')
    r = Operacoes::Digitar.call(operacao: primeira, usuario: admin,
                                dados: { numero_contrato: 'PROP-1', valor_total: 'R$ 5.000,00', valor_parcela: 'R$ 150,00' })
    assert r.ok?, r.erro
    assert_equal [primeira.id, segunda.id], s.reload.operacoes.map(&:id)
  end

  # 02 | MAN-03: data de pagamento só com Pago
  test 'MAN-03: status não pago não guarda data de pagamento e a retirada fica no histórico' do
    pago = status_contrato('pago', 'Pago')
    k = contrato(status: pago, data_pagamento: Date.current - 2)
    resultado = Contratos::AtualizarStatus.call(contrato: k, usuario: admin,
                                                dados: { g_status_contrato_id: status_contrato('em_analise', 'Em análise').id })
    assert resultado.ok?, resultado.erro
    assert_nil k.reload.data_pagamento
    assert(k.historicos.any? { |h| h.descricao.match?(/pagamento de .* retirado/) })

    novo = contrato(data_pagamento: Date.current)
    assert_nil novo.reload.data_pagamento, 'Em análise nunca nasce com pagamento'

    falta = Contratos::AtualizarStatus.call(contrato: novo, usuario: admin, dados: { g_status_contrato_id: pago.id })
    assert_not falta.ok?
    assert_includes falta.erro, 'obrigatória'
  end

  # 03 | busca por número do pedido e da proposta
  test '03: lista de solicitações acha pelo nº do pedido e pela proposta' do
    vend = pessoa('Vendedor Teste')
    ops = { '0' => { g_banco_id: banco('707', 'Daycoval').id, g_tipo_operacao_id: tipo_operacao.id, prazo: 96 } }
    s = Solicitacoes::Abrir.call(usuario: vend, cpf: CPF_VALIDO, nome: 'EDILSA TESTE',
                                 atributos: { tipo: 'digitacao', g_orgao_id: orgao('gov_ro').id, operacoes_attributes: ops }).registro
    Solicitacoes::Assumir.call(s, admin)
    status_contrato('em_analise', 'Em análise')
    r = Operacoes::Digitar.call(operacao: s.operacoes.first, usuario: admin,
                                dados: { numero_contrato: 'XPTO-778899', valor_total: 'R$ 5.000,00', valor_parcela: 'R$ 150,00' })
    assert r.ok?, r.erro

    sign_in admin
    get e_solicitacoes_path(busca: "##{s.id}")
    assert_includes response.body, "##{s.numero}"
    get e_solicitacoes_path(busca: 'XPTO-7788')
    assert_includes response.body, "##{s.numero}"
    get e_solicitacoes_path(busca: 'nao-existe-999')
    assert_not_includes response.body, "##{s.numero}"
    get andamento_e_contratos_path(proposta: '778899')
    assert_includes response.body, 'XPTO-778899'
  end

  # Contratos: resumo, exportação e exclusão
  test 'contratos: resumo conta tudo, exportação sai em planilha e só a gestão exclui' do
    25.times { |i| contrato(numero_contrato: "N#{i}") }
    irma = pessoa('Irma Opera', opera: true)
    sign_in irma
    get e_contratos_path
    assert_response :success
    assert_includes response.body, '<strong>25</strong> no total'
    assert_not_includes response.body, 'e_contratos selecionados'

    get e_contratos_path(format: :csv)
    assert_response :success
    assert_includes response.body, 'Proposta;Cliente;CPF'
    assert_equal 26, response.body.lines.size

    alvo = EContrato.first
    delete e_contrato_path(alvo)
    assert EContrato.exists?(alvo.id), 'quem só opera não exclui contrato'
  end
end
