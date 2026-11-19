# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# A jornada das telas da Solicitação nº 1, por HTTP, como o escritório usa.
class Solicitacao1TelasTest < ActionDispatch::IntegrationTest
  include SimpliGraph
  include Devise::Test::IntegrationHelpers

  setup { sign_in admin }

  test 'olho do cliente abre a ficha (antes dava erro 500)' do
    registro = cliente(g_orgaos: [orgao(GOrgao::GOV_RO)], data_admissao: Date.new(1997, 4, 15))
    get e_cliente_path(registro)
    assert_response :success
    assert_includes response.body, '529.982.247-25'
    assert_includes response.body, 'Gov. RO'
    assert_includes response.body, '15/04/1997'
  end

  test 'cadastro de cliente com máscaras, endereço completo e banco nos dados funcionais' do
    pvh = cidade('Porto Velho')
    post e_clientes_path, params: { e_cliente: {
      nome_completo: 'NOVO CLIENTE', cpf: '529.982.247-25', matricula: '123', telefone: '(69) 99999-8888',
      endereco: 'Rua A', numero: '10', bairro: 'Centro', complemento: 'Casa', endereco_g_cidade_id: pvh.id,
      cep: '76800-000', g_orgao_ids: ['', orgao.id]
    } }
    assert_redirected_to e_clientes_path
    registro = ECliente.find_by!(cpf: '52998224725')
    assert_equal 'Rua A, 10 - Centro - Casa - Porto Velho/RO - CEP 76800-000', registro.endereco_completo

    get new_e_cliente_path
    corpo = response.body
    assert_operator corpo.index('Endereço onde mora'), :<, corpo.index('Dados bancários')
    assert_operator corpo.index('id="step3"'), :<, corpo.index('Dados bancários')
    assert_not_includes corpo, 'Bairro que morra'
  end

  test 'busca de cliente aceita o CPF com ponto e traço' do
    cliente
    get e_clientes_path, params: { q: { nome_completo_or_cpf_cont: '529.982.247-25' } }
    assert_response :success
    assert_includes response.body, 'EDILSA TESTE'
    assert_not_includes response.body, '<th>Empresa</th>'
  end

  test 'cidade de nascimento segue a UF e a de moradia acha sem acento' do
    cidade('Porto Velho')
    sp = estado('SP', 'Sao Paulo')
    cidade('Campinas', sp)
    cidade('Ji-Paraná')

    get municipios_path, params: { g_estado_id: sp.id }
    assert_equal(['Campinas'], response.parsed_body.map { |c| c['nome'] })

    get municipios_path, params: { q: 'ji parana' }
    assert_equal([%w[Ji-Paraná RO]], response.parsed_body.map { |c| [c['nome'], c['uf']] })

    get municipios_path, params: { q: 'campinas', uf: 'RO' }
    assert_empty response.parsed_body
    get municipios_path, params: { q: 'campinas', uf: 'SP' }
    assert_equal(['Campinas'], response.parsed_body.map { |c| c['nome'] })
  end

  test 'novo contrato salva valor com vírgula, sem comissão, e aparece certo na lista e no início' do
    registro = cliente
    post e_contratos_path, params: { e_contrato: contrato_attrs(registro) }
    assert_redirected_to e_contratos_path
    contrato = EContrato.last
    assert_equal BigDecimal('8680.27'), contrato.valor_total
    assert_equal Date.new(2026, 11, 11), contrato.data_pagamento

    get e_contratos_path
    assert_includes response.body, 'R$ 8.680,27'
    assert_includes response.body, 'Número da Proposta'
    assert_includes response.body, 'Pref. PVH'

    get root_path
    assert_includes response.body, 'R$ 8.680,27'
  end

  test 'olho do contrato abre (antes dava erro 500) e a edição mostra as datas e o valor salvos' do
    contrato = EContrato.create!(contrato_attrs(cliente).merge(user: admin, e_empresa: empresa))
    get e_contrato_path(contrato)
    assert_response :success
    assert_includes response.body, 'R$ 8.680,27'
    assert_includes response.body, '11/11/2026'

    get edit_e_contrato_path(contrato)
    assert_includes response.body, 'value="2026-11-11"'
    assert_includes response.body, 'value="2026-11-10"'
    assert_includes response.body, 'value="8.680,27"'
  end

  test 'proposta sem tipo de margem e com observação' do
    get new_e_contrato_path
    assert_not_includes response.body, 'Tipo de Margem'
    assert_includes response.body, 'Observação'

    atributos = contrato_attrs(cliente).merge(observacao: "Cliente pediu retorno\nna sexta")
    post e_contratos_path, params: { e_contrato: atributos }
    assert_redirected_to e_contratos_path
    contrato = EContrato.last
    assert_nil contrato.g_margem_tipo_id
    get e_contrato_path(contrato)
    assert_includes response.body, "Cliente pediu retorno\nna sexta"
  end

  test 'ficha em PDF monta com cidade, endereço completo e observação' do
    pvh = cidade('Porto Velho')
    registro = cliente(g_cidade: pvh, endereco: 'Rua A', numero: '10', endereco_g_cidade: pvh)
    atributos = contrato_attrs(registro).merge(user: admin, e_empresa: empresa, observacao: 'Ligar antes')
    contrato = EContrato.create!(atributos)
    # A página que vira PDF (o wkhtmltopdf só existe na imagem Docker).
    html = EContratosController.render(template: 'e_contratos/pdf', layout: false, assigns: { e_contrato: contrato })
    assert_includes html, 'Rua A, 10 - Porto Velho/RO'
    assert_includes html, 'Ligar antes'
  end

  test 'contrato sem convênio volta com o aviso' do
    post e_contratos_path, params: { e_contrato: contrato_attrs(cliente).merge(g_orgao_id: '') }
    assert_response :unprocessable_entity
    assert_includes response.body, 'Convênio'
  end
end
