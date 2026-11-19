# frozen_string_literal: true

# Endereço de moradia na ordem que o escritório preenche: logradouro, número, bairro, complemento, cidade, UF e CEP.
# A UF vem da cidade escolhida; g_estado_id e g_cidade_id continuam sendo a naturalidade.
class AddEnderecoCompletoToEClientes < ActiveRecord::Migration[8.1]
  def up
    add_column :e_clientes, :numero, :string unless column_exists?(:e_clientes, :numero)
    add_column :e_clientes, :bairro, :string unless column_exists?(:e_clientes, :bairro)
    add_column :e_clientes, :complemento, :string unless column_exists?(:e_clientes, :complemento)
    add_column :e_clientes, :cep, :string unless column_exists?(:e_clientes, :cep)
    return if column_exists?(:e_clientes, :endereco_g_cidade_id)

    add_reference :e_clientes, :endereco_g_cidade, foreign_key: { to_table: :g_cidades }
  end

  def down
    if column_exists?(:e_clientes, :endereco_g_cidade_id)
      remove_reference :e_clientes, :endereco_g_cidade, foreign_key: { to_table: :g_cidades }
    end
    %i[numero bairro complemento cep].each do |coluna|
      remove_column :e_clientes, coluna if column_exists?(:e_clientes, coluna)
    end
  end
end
