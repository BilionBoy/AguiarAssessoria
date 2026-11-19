json.extract! e_cliente, :id, :e_empresa_id, :nome_completo, :cpf, :data_nascimento, :email, :telefone, :nome_social,
              :endereco, :matricula, :alfabetizado, :ultima_margem, :data_ultima_margem, :data_admissao, :pensionista, :numero_beneficio, :possui_representante_legal, :created_by, :updated_by, :deleted_at, :g_sexo_id, :g_estado_id, :g_cidade_id, :g_bairro_id, :g_orgao_ids, :numero, :bairro, :complemento, :cep, :endereco_g_cidade_id, :g_tipo_beneficio_id, :g_status_cliente_id, :created_at, :updated_at
json.url e_cliente_url(e_cliente, format: :json)
