# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Solicitação nº 003 (10/12/2026): ordem das listas, capa da proposta, admissão opcional, Digio/Amigoz e painel.
class Solicitacao3TelasTest < ActionDispatch::IntegrationTest
  include SimpliGraph
  include Devise::Test::IntegrationHelpers

  setup { sign_in admin }

  test 'lista de clientes em ordem alfabética' do
    cliente(nome_completo: 'ZULEIDE TESTE', cpf: '52998224725')
    cliente(nome_completo: 'ÁGATHA TESTE', cpf: '11144477735')
    cliente(nome_completo: 'BRUNO TESTE', cpf: '39053344705')
    get e_clientes_path
    corpo = response.body
    assert_operator corpo.index('ÁGATHA TESTE'), :<, corpo.index('BRUNO TESTE')
    assert_operator corpo.index('BRUNO TESTE'), :<, corpo.index('ZULEIDE TESTE')
  end

  test 'contrato adicionado por último aparece em cima' do
    registro = cliente
    antigo = EContrato.create!(contrato_attrs(registro).merge(numero_contrato: 'ANTIGO-1', user: admin, e_empresa: empresa))
    novo = EContrato.create!(contrato_attrs(registro).merge(numero_contrato: 'NOVO-2', user: admin, e_empresa: empresa))
    assert_equal [novo, antigo], EContrato.recentes_primeiro.to_a
    get e_contratos_path
    assert_operator response.body.index('NOVO-2'), :<, response.body.index('ANTIGO-1')
  end

  test 'Gov. RO sem data de admissão salva' do
    sem_admissao = ECliente.new(e_empresa: empresa, nome_completo: 'SEM ADMISSAO', cpf: CPF_VALIDO,
                                g_orgaos: [orgao(GOrgao::GOV_RO)])
    assert sem_admissao.valid?, sem_admissao.errors.full_messages.to_sentence
  end

  test 'Digio e Amigoz entram na lista de bancos' do
    Bancos::Atualizar.call
    assert_equal 'Digio', GBanco.find_by!(codigo: '335').nome_fantasia
    assert GBanco.exists?(nome_fantasia: 'Amigoz')
    assert_equal({ alterados: [] }, Bancos::Atualizar.call)
  end

  test 'capa da proposta: envia na ficha e abre no contrato' do
    registro = cliente
    capa = fixture_file_upload(Rails.root.join('public/layout/assets/img/template.png'), 'image/png')
    post e_contratos_path, params: { e_contrato: contrato_attrs(registro).merge(capa_proposta: capa) }
    contrato = EContrato.order(:id).last
    assert contrato.capa_proposta.attached?
    get e_contrato_path(contrato)
    assert_includes response.body, 'Capa da Proposta'
    assert_includes response.body, 'template.png'

    get new_e_contrato_path
    assert_includes response.body, 'e_contrato[capa_proposta]'
  end

  test 'painel mostra quantidade e valor total dos contratos' do
    EContrato.create!(contrato_attrs(cliente).merge(user: admin, e_empresa: empresa))
    get root_path
    assert_includes response.body, 'Quantidade de Contratos'
    assert_includes response.body, 'Valor Total dos Contratos'
    assert_includes response.body, 'R$ 8.680,27'
  end
end
