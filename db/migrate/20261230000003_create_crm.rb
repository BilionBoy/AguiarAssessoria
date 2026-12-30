# frozen_string_literal: true

class CreateCrm < ActiveRecord::Migration[8.1]
  def change
    add_column :e_solicitacoes, :classificacao, :string
    add_index :e_solicitacoes, :classificacao

    create_table :e_retornos do |t|
      t.references :e_empresa, null: false, foreign_key: true
      t.references :e_solicitacao, null: false, foreign_key: true
      t.references :responsavel, null: false, foreign_key: { to_table: :users }
      t.references :criado_por, null: false, foreign_key: { to_table: :users }
      t.references :encerrado_por, foreign_key: { to_table: :users }
      t.datetime :agendado_para, null: false
      t.string :assunto, null: false
      t.string :status, null: false, default: 'pendente'
      t.text :resultado
      t.datetime :encerrado_em
      t.timestamps
    end
    add_index :e_retornos, %i[responsavel_id status agendado_para], name: 'idx_retornos_agenda'
  end
end
