# frozen_string_literal: true

require 'test_helper'
require_relative '../support/simpli_graph'

# Solicitação nº 001, 2ª parte (19/11/2026): convênios do escritório e matrícula opcional.
class Solicitacao1ConveniosTest < ActiveSupport::TestCase
  include SimpliGraph

  LISTA = ['Gov. RO', 'INSS', 'Federal', 'Pref. PVH', 'IPAM PVH', 'Antecipação FGTS',
           'Crédito do Trabalhador', 'Outros'].freeze

  test 'Estado vira Gov. RO no mesmo registro, Municipal sem uso sai, e a lista fica na ordem pedida' do
    estado = GOrgao.create!(descricao: 'Estado')
    municipal = GOrgao.create!(descricao: 'Municipal')
    com_cliente = cliente(g_orgaos: [estado], data_admissao: Date.new(1997, 4, 15))

    resultado = Convenios::Atualizar.call

    assert_equal ['Municipal'], resultado[:removidos]
    assert_not GOrgao.exists?(municipal.id)
    assert_equal ['Gov. RO'], com_cliente.reload.g_orgaos.map(&:descricao)
    assert_equal estado.id, com_cliente.g_orgaos.first.id
    assert_equal LISTA, GOrgao.na_ordem.map(&:descricao)
  end

  test 'rodar de novo não muda nada' do
    Convenios::Atualizar.call
    ids = GOrgao.na_ordem.pluck(:id)
    assert_equal({ removidos: [], mantidos_em_uso: [] }, Convenios::Atualizar.call)
    assert_equal ids, GOrgao.na_ordem.pluck(:id)
  end

  test 'convênio fora da lista que está em uso não é apagado' do
    antigo = GOrgao.create!(descricao: 'Municipal')
    cliente(g_orgaos: [antigo])
    assert_equal ['Municipal'], Convenios::Atualizar.call[:mantidos_em_uso]
    assert GOrgao.exists?(antigo.id)
  end

  test 'matrícula não é mais obrigatória' do
    sem_matricula = ECliente.new(e_empresa: empresa, nome_completo: 'SEM MATRICULA', cpf: CPF_VALIDO,
                                 g_orgaos: [orgao(GOrgao::FEDERAL)])
    assert sem_matricula.valid?, sem_matricula.errors.full_messages.to_sentence
  end

  test 'as regras seguem o código mesmo se o nome do convênio for editado' do
    gov = orgao(GOrgao::GOV_RO)
    gov.update!(descricao: 'Governo de Rondônia')
    sem_admissao = ECliente.new(e_empresa: empresa, nome_completo: 'X', cpf: CPF_VALIDO, g_orgaos: [gov])
    assert_not sem_admissao.valid?
    assert sem_admissao.errors.added?(:data_admissao, :blank)

    inss = ECliente.new(e_empresa: empresa, nome_completo: 'Y', cpf: CPF_VALIDO, g_orgaos: [orgao(GOrgao::INSS)])
    assert_not inss.valid?
    assert inss.errors.added?(:numero_beneficio, :blank)
  end
end
