# frozen_string_literal: true

# Código do IBGE: chave estável para importar os 5.571 municípios sem duplicar os de Rondônia já cadastrados.
class AddCodigoIbgeToGCidades < ActiveRecord::Migration[8.1]
  def up
    add_column :g_cidades, :codigo_ibge, :integer unless column_exists?(:g_cidades, :codigo_ibge)
    add_index :g_cidades, :codigo_ibge, unique: true unless index_exists?(:g_cidades, :codigo_ibge)
  end

  def down
    remove_index :g_cidades, :codigo_ibge if index_exists?(:g_cidades, :codigo_ibge)
    remove_column :g_cidades, :codigo_ibge if column_exists?(:g_cidades, :codigo_ibge)
  end
end
