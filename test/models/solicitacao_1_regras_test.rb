# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Solicitação nº 1 (Andrezinho, 19/11/2026): valores, CPF, telefone, endereço e convênio.
class Solicitacao1RegrasTest < ActiveSupport::TestCase
  include SimpliGraph

  test 'valor em reais com vírgula vira o número certo, e não 8,68' do
    assert_equal '8680.27', ValorMonetario.parse('R$ 8.680,27')
    assert_equal '10000.00', ValorMonetario.parse('R$10.000,00')
    assert_equal '218.5', ValorMonetario.parse('218,5')
    assert_equal '8680.27', ValorMonetario.parse('8680.27')
    assert_nil ValorMonetario.parse('')
  end

  test 'contrato grava valor liberado com máscara, sem comissão, e exige convênio' do
    contrato = EContrato.new(contrato_attrs(cliente).merge(user: admin, e_empresa: empresa))
    assert contrato.save, contrato.errors.full_messages.to_sentence
    assert_equal BigDecimal('8680.27'), contrato.reload.valor_total
    assert_equal BigDecimal('218.63'), contrato.valor_parcela
    assert_nil contrato.valor_comissao

    contrato.g_orgao = nil
    assert_not contrato.valid?
    assert contrato.errors.added?(:g_orgao, :blank)
  end

  test 'CPF com máscara é gravado só com números e mostrado com ponto e traço' do
    registro = cliente(cpf: '529.982.247-25', telefone: '69999998888', cep: '76803611')
    assert_equal '52998224725', registro.cpf
    assert_equal '529.982.247-25', registro.cpf_formatado
    assert_equal '(69) 99999-8888', registro.telefone
    assert_equal '76803-611', registro.cep
  end

  test 'CPF inválido ou repetido não entra' do
    assert_not ECliente.new(e_empresa: empresa, nome_completo: 'X', cpf: '111.111.111-11', matricula: '1').valid?
    assert_not ECliente.new(e_empresa: empresa, nome_completo: 'X', cpf: '529.982.247-24', matricula: '1').valid?
    cliente
    duplicado = ECliente.new(e_empresa: empresa, nome_completo: 'Y', cpf: '52998224725', matricula: '2')
    assert_not duplicado.valid?
    assert duplicado.errors.added?(:cpf, :taken, value: '52998224725')
  end

  test 'endereço sai na ordem do escritório' do
    pvh = cidade('Porto Velho')
    registro = cliente(endereco: 'Av. dos Imigrantes', numero: '3463', bairro: 'Costa e Silva',
                       complemento: 'Sala 2', endereco_g_cidade: pvh, cep: '76803611')
    assert_equal 'Av. dos Imigrantes, 3463 - Costa e Silva - Sala 2 - Porto Velho/RO - CEP 76803-611',
                 registro.endereco_completo
  end

  test 'importação do IBGE não duplica e dá acento a quem já existia, sem trocar o id' do
    antiga = cidade('Ji-Parana')
    Municipios::ImportarIbge.call
    total = GCidade.count
    Municipios::ImportarIbge.call

    assert_equal total, GCidade.count
    assert_equal 'Ji-Paraná', antiga.reload.nome_fantasia
    assert_equal 1_100_122, antiga.codigo_ibge
    assert_equal 1, GCidade.where(g_estado: estado).where('nome_fantasia ILIKE ?', 'ji-paran%').count
  end
end
