# frozen_string_literal: true

# Código fixo do tipo de operação, para a lista do escritório ser aplicada sem depender do nome.
class AddCodigoToGTipoOperacoes < ActiveRecord::Migration[8.1]
  def up
    add_column :g_tipo_operacoes, :codigo, :string unless column_exists?(:g_tipo_operacoes, :codigo)
    add_index :g_tipo_operacoes, :codigo, unique: true unless index_exists?(:g_tipo_operacoes, :codigo)
  end

  def down
    remove_index :g_tipo_operacoes, :codigo if index_exists?(:g_tipo_operacoes, :codigo)
    remove_column :g_tipo_operacoes, :codigo if column_exists?(:g_tipo_operacoes, :codigo)
  end
end
