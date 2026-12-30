# frozen_string_literal: true

# Fase 2, respostas 5 a 7: estornos, adiantamentos, ajustes e fechamento com o corretor.
class CreateFechamentos < ActiveRecord::Migration[8.1]
  def change
    create_table :e_movimentos_corretor do |t|
      t.references :e_empresa, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :e_contrato, foreign_key: true
      t.string :tipo, null: false
      t.decimal :valor, precision: 12, scale: 2, null: false
      t.date :data, null: false
      t.text :observacao
      t.references :criado_por, foreign_key: { to_table: :users }
      t.datetime :cancelado_em
      t.timestamps
    end

    create_table :e_fechamentos do |t|
      t.references :e_empresa, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :status, null: false, default: 'rascunho'
      t.decimal :total_comissoes, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total_creditos, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total_descontos, precision: 12, scale: 2, null: false, default: 0
      t.decimal :total_liquido, precision: 12, scale: 2, null: false, default: 0
      t.date :pago_em
      t.text :observacao
      t.references :criado_por, foreign_key: { to_table: :users }
      t.references :pago_por, foreign_key: { to_table: :users }
      t.timestamps
    end

    create_table :e_fechamento_itens do |t|
      t.references :e_fechamento, null: false, foreign_key: true
      t.string :tipo, null: false
      t.references :e_contrato, foreign_key: true
      t.references :e_movimento_corretor, foreign_key: { to_table: :e_movimentos_corretor }
      t.decimal :valor, precision: 12, scale: 2, null: false
      t.timestamps
    end
    add_index :e_fechamento_itens, :e_contrato_id, unique: true, where: "tipo = 'comissao'", name: 'idx_fechamento_comissao_unica'
  end
end
