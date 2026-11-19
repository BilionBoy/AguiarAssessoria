# frozen_string_literal: true

# Código fixo do convênio: as regras do cadastro (benefício do INSS, admissão do Gov. RO) deixam de
# depender do nome, que o escritório pode editar na tela de Órgãos.
class AddCodigoToGOrgaos < ActiveRecord::Migration[8.1]
  def up
    add_column :g_orgaos, :codigo, :string unless column_exists?(:g_orgaos, :codigo)
    add_index :g_orgaos, :codigo, unique: true unless index_exists?(:g_orgaos, :codigo)
  end

  def down
    remove_index :g_orgaos, :codigo if index_exists?(:g_orgaos, :codigo)
    remove_column :g_orgaos, :codigo if column_exists?(:g_orgaos, :codigo)
  end
end
