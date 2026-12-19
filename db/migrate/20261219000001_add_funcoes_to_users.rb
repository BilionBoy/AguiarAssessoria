class AddFuncoesToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :opera, :boolean, default: false, null: false
    add_column :users, :vende, :boolean, default: true, null: false
    add_column :users, :ve_comissao_promotora, :boolean, default: false, null: false
    add_column :users, :gerencia_financeiro, :boolean, default: false, null: false
    add_column :users, :recebe_comissao_propria, :boolean, default: true, null: false
  end
end
