# frozen_string_literal: true

# Monta os dados mínimos sem as fixtures antigas do scaffold (que não batem mais com o schema).
module SimpliGraph
  CPF_VALIDO = '529.982.247-25'

  def self.included(base)
    base.fixture_table_names = []
  end

  def empresa
    @empresa ||= EEmpresa.create!(nome_fantasia: 'Aguiar Teste', razao_social: 'Aguiar Teste LTDA',
                                  cnpj: SecureRandom.random_number(10**14).to_s.rjust(14, '0'),
                                  g_cidade: cidade('Porto Velho'), endereco: 'Av. Teste, 1', email: 'aguiar@teste.com')
  end

  def estado(sigla = 'RO', nome = 'Rondonia')
    GEstado.find_or_create_by!(sigla: sigla) { |e| e.nome_fantasia = nome }
  end

  def cidade(nome, estado_da_cidade = estado)
    GCidade.find_or_create_by!(nome_fantasia: nome, g_estado: estado_da_cidade)
  end

  def orgao(codigo = 'pref_pvh')
    Convenios::Atualizar.call unless GOrgao.exists?(codigo: codigo)
    GOrgao.find_by!(codigo: codigo)
  end

  def admin
    @admin ||= User.create!(
      email: "admin#{SecureRandom.hex(3)}@teste.com", password: 'Senha@12345', nome_completo: 'Admin Teste',
      cpf: '11144477735', telefone: '(69) 99999-0000', e_empresa: empresa, must_change_password: false,
      g_tipo_usuario: GTipoUsuario.find_or_create_by!(codigo: 'admin') { |t| t.descricao = 'Admin' },
      g_status_user: GStatusUser.find_or_create_by!(codigo: 'ativo') { |s| s.descricao = 'Ativo' }
    )
  end

  def cliente(**attrs)
    padrao = { e_empresa: empresa, nome_completo: 'EDILSA TESTE', cpf: CPF_VALIDO, matricula: '300157349' }
    ECliente.create!(padrao.merge(attrs))
  end

  def tipo_operacao(codigo = 'novo')
    TiposOperacao::Atualizar.call unless GTipoOperacao.exists?(codigo: codigo)
    GTipoOperacao.find_by!(codigo: codigo)
  end

  def contrato_attrs(cliente_registro, tipo_operacao_id: nil)
    {
      e_cliente_id: cliente_registro.id, g_orgao_id: orgao.id, numero_contrato: '833868510',
      g_banco_id: GBanco.find_or_create_by!(codigo: '707') { |b| b.nome_fantasia = 'Banco Daycoval' }.id,
      g_status_contrato_id: GStatusContrato.find_or_create_by!(descricao: 'Pago').id,
      g_tipo_operacao_id: tipo_operacao_id || tipo_operacao.id,
      g_margem_tipo_id: GMargemTipo.find_or_create_by!(descricao: 'Margem consignavel').id,
      quantidade_parcelas: '96', valor_parcela: 'R$ 218,63', valor_total: 'R$ 8.680,27', valor_comissao: '',
      data_pagamento: '2026-11-11', data_cadastro: '2026-11-10'
    }
  end
end
