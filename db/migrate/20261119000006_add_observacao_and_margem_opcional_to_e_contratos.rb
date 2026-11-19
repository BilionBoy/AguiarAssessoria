# frozen_string_literal: true

# Campo de observação da proposta; o tipo de margem sai da ficha (o tipo de operação já basta) e a coluna
# passa a aceitar vazio, sem apagar o que já foi gravado.
class AddObservacaoAndMargemOpcionalToEContratos < ActiveRecord::Migration[8.1]
  def up
    add_column :e_contratos, :observacao, :text unless column_exists?(:e_contratos, :observacao)
    change_column_null :e_contratos, :g_margem_tipo_id, true
  end

  def down
    change_column_null :e_contratos, :g_margem_tipo_id, false
    remove_column :e_contratos, :observacao if column_exists?(:e_contratos, :observacao)
  end
end
