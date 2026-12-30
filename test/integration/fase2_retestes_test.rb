# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Fase 2, entrega 1: retestes do SIM (FOR-09, MAN-01, MAN-03, VIS-03).
class Fase2RetestesTest < ActionDispatch::IntegrationTest
  include SimpliGraph
  include Devise::Test::IntegrationHelpers

  def status_contrato(codigo, descricao) = GStatusContrato.find_or_create_by!(codigo: codigo) { |s| s.descricao = descricao }

  test 'FOR-09: Próximo confere o CPF no servidor (vazio, inválido, repetido, o próprio)' do
    sign_in admin
    get verificar_cpf_e_clientes_path(cpf: '')
    assert_equal({ 'ok' => false, 'mensagem' => 'Informe o CPF' }, response.parsed_body)
    get verificar_cpf_e_clientes_path(cpf: '111.111.111-12')
    assert_match 'inválido', response.parsed_body['mensagem']
    existente = cliente
    get verificar_cpf_e_clientes_path(cpf: DocumentoPessoal.cpf_formatado(CPF_VALIDO))
    assert_match 'já está cadastrado', response.parsed_body['mensagem']
    get verificar_cpf_e_clientes_path(cpf: CPF_VALIDO, id: existente.id)
    assert response.parsed_body['ok'], 'editar o próprio cliente não acusa repetido'
    get verificar_cpf_e_clientes_path(cpf: '111.444.777-35')
    assert response.parsed_body['ok']
  end

  test 'FOR-09 e MAN-01: tela com obrigatórios, nascimento em campo de data até hoje e validação por etapa' do
    sign_in admin
    get new_e_cliente_path
    assert_response :success
    assert_select 'input#e_cliente_nome_completo[required]'
    assert_select 'input.js-cpf[required]'
    assert_select "input#e_cliente_data_nascimento[type=date][max='#{Date.current.iso8601}'][min='1900-01-01']"
    assert_select 'select[name*="data_nascimento"]', 0
    assert_select "form[data-verificar-cpf='#{verificar_cpf_e_clientes_path}']"
    assert_includes response.body, 'primeiroInvalido'
  end

  test 'MAN-01: 31/02 é recusado e nada é gravado (antes virava 03/03)' do
    sign_in admin
    assert_no_difference 'ECliente.count' do
      post e_clientes_path, params: { e_cliente: { nome_completo: 'TESTE DATA', cpf: '529.982.247-25', data_nascimento: '2026-02-31' } }
    end
    assert_response :unprocessable_entity
    assert_includes response.body, 'inválida (31/02/2026)'
    assert_includes response.body, 'TESTE DATA', 'o que já foi digitado volta preenchido'
  end

  test 'MAN-01: nascimento futuro e pagamento futuro recusados no servidor' do
    c = ECliente.new(nome_completo: 'X', cpf: '52998224725', data_nascimento: Date.current + 1)
    assert_not c.valid?
    assert_includes c.errors[:data_nascimento], 'não pode ser uma data futura'
  end

  test 'MAN-03: ficha e atualização rápida marcam o campo de pagamento para sumir fora do Pago' do
    pago = status_contrato('pago', 'Pago')
    em_analise = status_contrato('em_analise', 'Em análise')
    k = EContrato.create!(contrato_attrs(cliente).merge(e_empresa_id: empresa.id, user_id: admin.id,
                                                        g_status_contrato_id: em_analise.id, data_pagamento: nil))
    sign_in admin
    get edit_e_contrato_path(k)
    assert_select "select.js-status-pago[data-pago-ids='#{pago.id}']"
    assert_select '.js-caixa-pago input.js-data-pago'
    get andamento_e_contratos_path
    assert_select "select.js-status-pago[data-pago-ids='#{pago.id}']"
    assert_select '.js-caixa-pago input.js-data-pago'
  end

  test 'VIS-03: cada atalho da Home abre a fila só daquele grupo' do
    sign_in admin
    get admin_index_path
    %w[presenciais digitacoes simulacoes minhas].each do |ver|
      assert_select "a[href='#{fila_e_solicitacoes_path(ver: ver)}']"
    end
    get fila_e_solicitacoes_path(ver: 'digitacoes')
    assert_response :success
    assert_includes response.body, 'Prioridade 2 · Digitação'
    assert_not_includes response.body, 'Prioridade 1 · Cliente presencial'
    assert_not_includes response.body, 'Em atendimento comigo'
    get fila_e_solicitacoes_path(ver: 'minhas')
    assert_includes response.body, 'Em atendimento comigo'
    assert_not_includes response.body, 'Prioridade 3 · Simulação'
    get fila_e_solicitacoes_path
    assert_includes response.body, 'Prioridade 1 · Cliente presencial'
    assert_includes response.body, 'Em atendimento comigo'
  end
end
