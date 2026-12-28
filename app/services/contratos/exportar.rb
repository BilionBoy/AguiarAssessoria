# frozen_string_literal: true

require 'csv'

module Contratos
  # Planilha da lista de contratos com o mesmo filtro da tela (abre no Excel em português).
  module Exportar
    module_function

    COLUNAS = ['Proposta', 'Cliente', 'CPF', 'Convênio', 'Banco', 'Tipo de operação', 'Status', 'Valor liberado',
               'Parcelas', 'Valor da parcela', 'Data de cadastro', 'Data de pagamento', 'Corretor', 'Digitador'].freeze

    def call(escopo)
      linhas = escopo.includes(:e_cliente, :g_orgao, :g_banco, :g_tipo_operacao, :g_status_contrato, :user, :digitador)
      corpo = CSV.generate(col_sep: ';') do |csv|
        csv << COLUNAS
        linhas.find_each { |c| csv << linha(c) }
      end
      "\uFEFF#{corpo}"
    end

    def linha(c)
      [c.numero_contrato, c.e_cliente&.nome_completo, c.e_cliente&.cpf_formatado, c.g_orgao&.descricao, c.g_banco&.nome_fantasia,
       c.g_tipo_operacao&.descricao, c.g_status_contrato&.descricao, decimal(c.valor_total), c.quantidade_parcelas,
       decimal(c.valor_parcela), data(c.data_cadastro), data(c.data_pagamento), c.user&.nome_completo, c.digitador&.nome_completo]
    end

    def decimal(valor) = valor && format('%.2f', valor).tr('.', ',')
    def data(valor) = valor&.strftime('%d/%m/%Y')
  end
end
