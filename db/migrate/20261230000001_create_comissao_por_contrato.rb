# frozen_string_literal: true

# Fase 2, respostas 1 a 4: promotora, repasse por contrato e as datas da comissão.
class CreateComissaoPorContrato < ActiveRecord::Migration[8.1]
  def change
    create_table :g_promotoras do |t|
      t.string :nome, null: false
      t.boolean :ativa, null: false, default: true
      t.timestamps
    end
    add_index :g_promotoras, :nome, unique: true

    change_table :e_contratos, bulk: true do |t|
      t.references :g_promotora, foreign_key: true
      t.decimal :percentual_repasse, precision: 7, scale: 4
      t.date :comissao_recebida_em
      t.decimal :comissao_corretor, precision: 12, scale: 2
    end
  end
end
