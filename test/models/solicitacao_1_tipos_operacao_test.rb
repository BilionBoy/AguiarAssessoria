# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Solicitação nº 001, 3ª parte (19/11/2026): tipos de operação do escritório.
class Solicitacao1TiposOperacaoTest < ActiveSupport::TestCase
  include SimpliGraph

  LISTA = ['Novo', 'Refinanciamento', 'Cartão Consignado', 'Cartão Benefício', 'Portabilidade',
           'Refin. Portabilidade', 'Saque Cartão', 'Antecipação 13° Salário'].freeze

  test '"Novo contrato" em uso vira "Novo" no mesmo registro, o que sobra sem uso sai e a ordem é a pedida' do
    novo = GTipoOperacao.create!(descricao: 'Novo contrato')
    beneficio = GTipoOperacao.create!(descricao: 'Cartao beneficio')
    GTipoOperacao.create!(descricao: 'Saque complementar')
    atributos = contrato_attrs(cliente, tipo_operacao_id: novo.id).merge(user: admin, e_empresa: empresa)
    contrato = EContrato.create!(atributos)

    resultado = TiposOperacao::Atualizar.call

    assert_equal ['Saque complementar'], resultado[:removidos]
    assert_equal 'Novo', contrato.reload.g_tipo_operacao.descricao
    assert_equal novo.id, contrato.g_tipo_operacao_id
    assert_equal 'Cartão Benefício', beneficio.reload.descricao
    assert_equal LISTA, GTipoOperacao.na_ordem.map(&:descricao)
    assert_equal({ removidos: [], mantidos_em_uso: [] }, TiposOperacao::Atualizar.call)
  end
end
