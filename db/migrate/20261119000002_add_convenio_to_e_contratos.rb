# frozen_string_literal: true

# Convênio do contrato (Estado, INSS, Federal, Municipal) e comissão opcional:
# nem sempre se sabe a comissão no cadastro.
class AddConvenioToEContratos < ActiveRecord::Migration[8.1]
  def up
    add_reference :e_contratos, :g_orgao, foreign_key: true unless column_exists?(:e_contratos, :g_orgao_id)
    change_column_null :e_contratos, :valor_comissao, true
  end

  def down
    change_column_null :e_contratos, :valor_comissao, false, 0
    remove_reference :e_contratos, :g_orgao, foreign_key: true if column_exists?(:e_contratos, :g_orgao_id)
  end
end
