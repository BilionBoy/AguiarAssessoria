# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Solicitação nº 002 (30/11/2026): bancos sem a palavra "Banco" e Quero Mais + na lista.
class Solicitacao2BancosTest < ActiveSupport::TestCase
  include SimpliGraph

  test 'renomeia no mesmo registro, mantém Banco do Brasil, inclui Quero Mais + e é idempotente' do
    daycoval = GBanco.create!(codigo: '707', nome_fantasia: 'Banco Daycoval')
    bb = GBanco.create!(codigo: '001', nome_fantasia: 'Banco do Brasil')
    atributos = contrato_attrs(cliente).merge(user: admin, e_empresa: empresa, g_banco_id: daycoval.id)
    contrato = EContrato.create!(atributos)

    Bancos::Atualizar.call

    assert_equal 'Daycoval', contrato.reload.g_banco.nome_fantasia
    assert_equal 'Banco do Brasil', bb.reload.nome_fantasia
    assert GBanco.exists?(nome_fantasia: 'Quero Mais +')
    assert_empty GBanco.where('nome_fantasia LIKE ?', 'Banco %').where.not(codigo: '001')
    assert_equal({ alterados: [] }, Bancos::Atualizar.call)
  end
end
