class AddAndamentoToEContratos < ActiveRecord::Migration[8.1]
  def change
    change_column_null :e_contratos, :data_pagamento, true
    add_reference :e_contratos, :digitador, foreign_key: { to_table: :users }
    add_reference :e_contratos, :status_atualizado_por, foreign_key: { to_table: :users }
    add_column :e_contratos, :data_digitacao, :date
    add_column :e_contratos, :status_atualizado_em, :datetime
    add_column :g_status_contratos, :codigo, :string
    add_index :g_status_contratos, :codigo, unique: true
  end
end
