# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_30_000004) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "e_clientes", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.string "nome_completo", null: false
    t.string "cpf", null: false
    t.date "data_nascimento"
    t.string "email"
    t.string "telefone"
    t.string "nome_social"
    t.string "endereco"
    t.string "matricula"
    t.boolean "alfabetizado", default: true
    t.decimal "ultima_margem", precision: 10, scale: 2
    t.date "data_ultima_margem"
    t.boolean "pensionista", default: false
    t.string "numero_beneficio"
    t.boolean "possui_representante_legal", default: false
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.bigint "g_sexo_id"
    t.bigint "g_estado_id"
    t.bigint "g_cidade_id"
    t.bigint "g_bairro_id"
    t.bigint "g_orgao_id"
    t.bigint "g_tipo_beneficio_id"
    t.bigint "g_status_cliente_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "agencia"
    t.string "conta"
    t.datetime "data_admissao"
    t.string "nome_representante_legal"
    t.string "cpf_representante_legal"
    t.string "nome_instituidor"
    t.string "matricula_instituidor"
    t.bigint "g_banco_id"
    t.string "numero"
    t.string "bairro"
    t.string "complemento"
    t.string "cep"
    t.bigint "endereco_g_cidade_id"
    t.index ["cpf"], name: "index_e_clientes_on_cpf", unique: true
    t.index ["e_empresa_id"], name: "index_e_clientes_on_e_empresa_id"
    t.index ["email"], name: "index_e_clientes_on_email"
    t.index ["endereco_g_cidade_id"], name: "index_e_clientes_on_endereco_g_cidade_id"
    t.index ["g_bairro_id"], name: "index_e_clientes_on_g_bairro_id"
    t.index ["g_banco_id"], name: "index_e_clientes_on_g_banco_id"
    t.index ["g_cidade_id"], name: "index_e_clientes_on_g_cidade_id"
    t.index ["g_estado_id"], name: "index_e_clientes_on_g_estado_id"
    t.index ["g_orgao_id"], name: "index_e_clientes_on_g_orgao_id"
    t.index ["g_sexo_id"], name: "index_e_clientes_on_g_sexo_id"
    t.index ["g_status_cliente_id"], name: "index_e_clientes_on_g_status_cliente_id"
    t.index ["g_tipo_beneficio_id"], name: "index_e_clientes_on_g_tipo_beneficio_id"
  end

  create_table "e_clientes_g_orgaos", id: false, force: :cascade do |t|
    t.bigint "e_cliente_id", null: false
    t.bigint "g_orgao_id", null: false
    t.index ["e_cliente_id", "g_orgao_id"], name: "index_e_clientes_g_orgaos_on_e_cliente_id_and_g_orgao_id", unique: true
  end

  create_table "e_contratos", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "e_cliente_id", null: false
    t.bigint "user_id", null: false
    t.bigint "g_banco_id", null: false
    t.bigint "g_status_contrato_id", null: false
    t.bigint "g_tipo_operacao_id", null: false
    t.bigint "g_margem_tipo_id"
    t.string "numero_contrato", null: false
    t.string "produto"
    t.decimal "valor_total", null: false
    t.integer "quantidade_parcelas", null: false
    t.decimal "valor_parcela", null: false
    t.decimal "valor_comissao"
    t.date "data_pagamento"
    t.date "data_cadastro", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "g_orgao_id"
    t.text "observacao"
    t.bigint "digitador_id"
    t.bigint "status_atualizado_por_id"
    t.date "data_digitacao"
    t.datetime "status_atualizado_em"
    t.bigint "g_promotora_id"
    t.decimal "percentual_repasse", precision: 7, scale: 4
    t.date "comissao_recebida_em"
    t.decimal "comissao_corretor", precision: 12, scale: 2
    t.index ["digitador_id"], name: "index_e_contratos_on_digitador_id"
    t.index ["e_cliente_id"], name: "index_e_contratos_on_e_cliente_id"
    t.index ["e_empresa_id"], name: "index_e_contratos_on_e_empresa_id"
    t.index ["g_banco_id"], name: "index_e_contratos_on_g_banco_id"
    t.index ["g_margem_tipo_id"], name: "index_e_contratos_on_g_margem_tipo_id"
    t.index ["g_orgao_id"], name: "index_e_contratos_on_g_orgao_id"
    t.index ["g_promotora_id"], name: "index_e_contratos_on_g_promotora_id"
    t.index ["g_status_contrato_id"], name: "index_e_contratos_on_g_status_contrato_id"
    t.index ["g_tipo_operacao_id"], name: "index_e_contratos_on_g_tipo_operacao_id"
    t.index ["status_atualizado_por_id"], name: "index_e_contratos_on_status_atualizado_por_id"
    t.index ["user_id"], name: "index_e_contratos_on_user_id"
  end

  create_table "e_empresas", force: :cascade do |t|
    t.string "razao_social"
    t.string "cnpj"
    t.string "endereco"
    t.string "email"
    t.string "telefone"
    t.bigint "g_cidade_id"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "nome_fantasia"
    t.index ["g_cidade_id"], name: "index_e_empresas_on_g_cidade_id"
  end

  create_table "e_expedientes", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.string "hora_inicio", default: "08:00", null: false
    t.string "hora_fim", default: "19:00", null: false
    t.boolean "sabado", default: false, null: false
    t.boolean "domingo", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["e_empresa_id"], name: "index_e_expedientes_on_e_empresa_id", unique: true
  end

  create_table "e_fechamento_itens", force: :cascade do |t|
    t.bigint "e_fechamento_id", null: false
    t.string "tipo", null: false
    t.bigint "e_contrato_id"
    t.bigint "e_movimento_corretor_id"
    t.decimal "valor", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["e_contrato_id"], name: "idx_fechamento_comissao_unica", unique: true, where: "((tipo)::text = 'comissao'::text)"
    t.index ["e_contrato_id"], name: "index_e_fechamento_itens_on_e_contrato_id"
    t.index ["e_fechamento_id"], name: "index_e_fechamento_itens_on_e_fechamento_id"
    t.index ["e_movimento_corretor_id"], name: "index_e_fechamento_itens_on_e_movimento_corretor_id"
  end

  create_table "e_fechamentos", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "user_id", null: false
    t.string "status", default: "rascunho", null: false
    t.decimal "total_comissoes", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_creditos", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_descontos", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total_liquido", precision: 12, scale: 2, default: "0.0", null: false
    t.date "pago_em"
    t.text "observacao"
    t.bigint "criado_por_id"
    t.bigint "pago_por_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["criado_por_id"], name: "index_e_fechamentos_on_criado_por_id"
    t.index ["e_empresa_id"], name: "index_e_fechamentos_on_e_empresa_id"
    t.index ["pago_por_id"], name: "index_e_fechamentos_on_pago_por_id"
    t.index ["user_id"], name: "index_e_fechamentos_on_user_id"
  end

  create_table "e_historicos", force: :cascade do |t|
    t.string "registro_type", null: false
    t.bigint "registro_id", null: false
    t.bigint "user_id"
    t.string "acao", null: false
    t.string "descricao"
    t.datetime "created_at", null: false
    t.index ["registro_type", "registro_id"], name: "index_e_historicos_on_registro"
    t.index ["user_id"], name: "index_e_historicos_on_user_id"
  end

  create_table "e_lote_itens", force: :cascade do |t|
    t.bigint "e_lote_id", null: false
    t.bigint "e_solicitacao_id"
    t.integer "linha", null: false
    t.string "cpf", null: false
    t.string "nome"
    t.string "identificador"
    t.string "especie"
    t.string "status", default: "pronto", null: false
    t.string "mensagem"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["e_lote_id", "cpf"], name: "index_e_lote_itens_on_e_lote_id_and_cpf", unique: true
    t.index ["e_lote_id"], name: "index_e_lote_itens_on_e_lote_id"
    t.index ["e_solicitacao_id"], name: "index_e_lote_itens_on_e_solicitacao_id"
  end

  create_table "e_lotes", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "vendedor_id", null: false
    t.bigint "g_orgao_id", null: false
    t.text "observacao"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["e_empresa_id"], name: "index_e_lotes_on_e_empresa_id"
    t.index ["g_orgao_id"], name: "index_e_lotes_on_g_orgao_id"
    t.index ["vendedor_id"], name: "index_e_lotes_on_vendedor_id"
  end

  create_table "e_metas", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "user_id"
    t.decimal "valor_meta", precision: 12, scale: 2, null: false
    t.date "referencia", null: false
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["e_empresa_id"], name: "index_e_metas_on_e_empresa_id"
    t.index ["user_id"], name: "index_e_metas_on_user_id"
  end

  create_table "e_modos_especiais", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "criado_por_id", null: false
    t.bigint "encerrado_por_id"
    t.string "motivo", null: false
    t.bigint "g_orgao_ids", default: [], null: false, array: true
    t.datetime "inicio_em", null: false
    t.datetime "fim_em", null: false
    t.string "hora_inicio", null: false
    t.string "hora_fim", null: false
    t.boolean "sabado", default: true, null: false
    t.boolean "domingo", default: false, null: false
    t.datetime "encerrado_em"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["criado_por_id"], name: "index_e_modos_especiais_on_criado_por_id"
    t.index ["e_empresa_id"], name: "index_e_modos_especiais_on_e_empresa_id"
    t.index ["encerrado_por_id"], name: "index_e_modos_especiais_on_encerrado_por_id"
  end

  create_table "e_movimentos_corretor", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "user_id", null: false
    t.bigint "e_contrato_id"
    t.string "tipo", null: false
    t.decimal "valor", precision: 12, scale: 2, null: false
    t.date "data", null: false
    t.text "observacao"
    t.bigint "criado_por_id"
    t.datetime "cancelado_em"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["criado_por_id"], name: "index_e_movimentos_corretor_on_criado_por_id"
    t.index ["e_contrato_id"], name: "index_e_movimentos_corretor_on_e_contrato_id"
    t.index ["e_empresa_id"], name: "index_e_movimentos_corretor_on_e_empresa_id"
    t.index ["user_id"], name: "index_e_movimentos_corretor_on_user_id"
  end

  create_table "e_ofertas", force: :cascade do |t|
    t.bigint "e_solicitacao_id", null: false
    t.bigint "g_banco_id"
    t.bigint "g_tipo_operacao_id"
    t.bigint "autor_id", null: false
    t.string "produto"
    t.integer "prazo"
    t.decimal "valor_parcela", precision: 12, scale: 2
    t.decimal "valor_liberado", precision: 12, scale: 2
    t.text "observacao"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["autor_id"], name: "index_e_ofertas_on_autor_id"
    t.index ["e_solicitacao_id"], name: "index_e_ofertas_on_e_solicitacao_id"
    t.index ["g_banco_id"], name: "index_e_ofertas_on_g_banco_id"
    t.index ["g_tipo_operacao_id"], name: "index_e_ofertas_on_g_tipo_operacao_id"
  end

  create_table "e_operacoes", force: :cascade do |t|
    t.bigint "e_solicitacao_id", null: false
    t.bigint "e_oferta_id"
    t.bigint "g_orgao_id"
    t.bigint "g_tipo_operacao_id", null: false
    t.bigint "g_banco_id", null: false
    t.bigint "e_contrato_id"
    t.string "produto"
    t.integer "prazo"
    t.decimal "valor_parcela", precision: 12, scale: 2
    t.decimal "valor_liberado", precision: 12, scale: 2
    t.text "observacao"
    t.string "status", default: "aguardando", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["e_contrato_id"], name: "index_e_operacoes_on_e_contrato_id"
    t.index ["e_oferta_id"], name: "index_e_operacoes_on_e_oferta_id"
    t.index ["e_solicitacao_id"], name: "index_e_operacoes_on_e_solicitacao_id"
    t.index ["g_banco_id"], name: "index_e_operacoes_on_g_banco_id"
    t.index ["g_orgao_id"], name: "index_e_operacoes_on_g_orgao_id"
    t.index ["g_tipo_operacao_id"], name: "index_e_operacoes_on_g_tipo_operacao_id"
  end

  create_table "e_pendencias", force: :cascade do |t|
    t.bigint "e_solicitacao_id", null: false
    t.bigint "e_operacao_id"
    t.bigint "e_contrato_id"
    t.bigint "solicitada_por_id", null: false
    t.bigint "respondida_por_id"
    t.string "motivo", null: false
    t.text "detalhe"
    t.text "retorno"
    t.string "status", default: "aberta", null: false
    t.datetime "respondida_em"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["e_contrato_id"], name: "index_e_pendencias_on_e_contrato_id"
    t.index ["e_operacao_id"], name: "index_e_pendencias_on_e_operacao_id"
    t.index ["e_solicitacao_id"], name: "index_e_pendencias_on_e_solicitacao_id"
    t.index ["respondida_por_id"], name: "index_e_pendencias_on_respondida_por_id"
    t.index ["solicitada_por_id"], name: "index_e_pendencias_on_solicitada_por_id"
  end

  create_table "e_pendencias_bancarias", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "e_contrato_id", null: false
    t.bigint "aberta_por_id", null: false
    t.bigint "responsavel_id", null: false
    t.bigint "resolvida_por_id"
    t.string "motivo", null: false
    t.string "lado", null: false
    t.text "detalhe", null: false
    t.text "resposta"
    t.string "status", default: "aberta", null: false
    t.datetime "respondida_em"
    t.datetime "resolvida_em"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["aberta_por_id"], name: "index_e_pendencias_bancarias_on_aberta_por_id"
    t.index ["e_contrato_id"], name: "index_e_pendencias_bancarias_on_e_contrato_id"
    t.index ["e_empresa_id"], name: "index_e_pendencias_bancarias_on_e_empresa_id"
    t.index ["resolvida_por_id"], name: "index_e_pendencias_bancarias_on_resolvida_por_id"
    t.index ["responsavel_id", "status"], name: "index_e_pendencias_bancarias_on_responsavel_id_and_status"
    t.index ["responsavel_id"], name: "index_e_pendencias_bancarias_on_responsavel_id"
  end

  create_table "e_retornos", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "e_solicitacao_id", null: false
    t.bigint "responsavel_id", null: false
    t.bigint "criado_por_id", null: false
    t.bigint "encerrado_por_id"
    t.datetime "agendado_para", null: false
    t.string "assunto", null: false
    t.string "status", default: "pendente", null: false
    t.text "resultado"
    t.datetime "encerrado_em"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["criado_por_id"], name: "index_e_retornos_on_criado_por_id"
    t.index ["e_empresa_id"], name: "index_e_retornos_on_e_empresa_id"
    t.index ["e_solicitacao_id"], name: "index_e_retornos_on_e_solicitacao_id"
    t.index ["encerrado_por_id"], name: "index_e_retornos_on_encerrado_por_id"
    t.index ["responsavel_id", "status", "agendado_para"], name: "idx_retornos_agenda"
    t.index ["responsavel_id"], name: "index_e_retornos_on_responsavel_id"
  end

  create_table "e_solicitacao_vinculos", force: :cascade do |t|
    t.bigint "e_solicitacao_id", null: false
    t.string "identificador"
    t.string "especie"
    t.decimal "margem_disponivel", precision: 12, scale: 2
    t.decimal "margem_cartao", precision: 12, scale: 2
    t.decimal "margem_beneficio", precision: 12, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "pensionista", default: false, null: false
    t.string "instituidor"
    t.index ["e_solicitacao_id"], name: "index_e_solicitacao_vinculos_on_e_solicitacao_id"
  end

  create_table "e_solicitacoes", force: :cascade do |t|
    t.bigint "e_empresa_id", null: false
    t.bigint "e_cliente_id", null: false
    t.bigint "g_orgao_id"
    t.bigint "vendedor_id", null: false
    t.bigint "operador_id"
    t.bigint "origem_id"
    t.string "tipo", null: false
    t.string "status", default: "aguardando", null: false
    t.boolean "presencial", default: false, null: false
    t.integer "prioridade", default: 3, null: false
    t.string "telefone_consulta"
    t.text "observacao"
    t.text "resposta"
    t.text "motivo_cancelamento"
    t.datetime "assumida_em"
    t.datetime "concluida_em"
    t.datetime "entrou_na_fila_em", null: false
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "classificacao"
    t.bigint "e_lote_id"
    t.index ["classificacao"], name: "index_e_solicitacoes_on_classificacao"
    t.index ["e_cliente_id"], name: "index_e_solicitacoes_on_e_cliente_id"
    t.index ["e_empresa_id"], name: "index_e_solicitacoes_on_e_empresa_id"
    t.index ["e_lote_id"], name: "index_e_solicitacoes_on_e_lote_id"
    t.index ["g_orgao_id"], name: "index_e_solicitacoes_on_g_orgao_id"
    t.index ["operador_id"], name: "index_e_solicitacoes_on_operador_id"
    t.index ["origem_id"], name: "index_e_solicitacoes_on_origem_id"
    t.index ["status", "prioridade", "entrou_na_fila_em"], name: "index_e_solicitacoes_fila"
    t.index ["vendedor_id"], name: "index_e_solicitacoes_on_vendedor_id"
  end

  create_table "e_solicitacoes_g_bancos", id: false, force: :cascade do |t|
    t.bigint "e_solicitacao_id", null: false
    t.bigint "g_banco_id", null: false
    t.index ["e_solicitacao_id", "g_banco_id"], name: "index_e_solicitacoes_g_bancos_unico", unique: true
    t.index ["g_banco_id"], name: "index_e_solicitacoes_g_bancos_on_g_banco_id"
  end

  create_table "g_bairros", force: :cascade do |t|
    t.string "descricao"
    t.bigint "g_cidade_id"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["g_cidade_id"], name: "index_g_bairros_on_g_cidade_id"
  end

  create_table "g_bancos", force: :cascade do |t|
    t.string "nome_fantasia"
    t.string "codigo"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "g_cidades", force: :cascade do |t|
    t.string "nome_fantasia"
    t.bigint "g_estado_id"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "codigo_ibge"
    t.index ["codigo_ibge"], name: "index_g_cidades_on_codigo_ibge", unique: true
    t.index ["g_estado_id"], name: "index_g_cidades_on_g_estado_id"
  end

  create_table "g_estados", force: :cascade do |t|
    t.string "nome_fantasia"
    t.string "sigla"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "g_margem_tipos", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "g_orgaos", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "codigo"
    t.index ["codigo"], name: "index_g_orgaos_on_codigo", unique: true
  end

  create_table "g_promotoras", force: :cascade do |t|
    t.string "nome", null: false
    t.boolean "ativa", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["nome"], name: "index_g_promotoras_on_nome", unique: true
  end

  create_table "g_sexos", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "g_status_clientes", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "g_status_contratos", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "codigo"
    t.index ["codigo"], name: "index_g_status_contratos_on_codigo", unique: true
  end

  create_table "g_status_users", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "codigo", null: false
    t.index ["codigo"], name: "index_g_status_users_on_codigo", unique: true
  end

  create_table "g_tipo_beneficios", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "g_tipo_operacoes", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "codigo"
    t.index ["codigo"], name: "index_g_tipo_operacoes_on_codigo", unique: true
  end

  create_table "g_tipo_usuarios", force: :cascade do |t|
    t.string "descricao"
    t.string "created_by"
    t.string "updated_by"
    t.datetime "deleted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "codigo", null: false
    t.index ["codigo"], name: "index_g_tipo_usuarios_on_codigo", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "nome_completo"
    t.string "cpf"
    t.string "telefone"
    t.bigint "g_tipo_usuario_id", null: false
    t.bigint "e_empresa_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "g_status_user_id", default: 1, null: false
    t.boolean "must_change_password", default: false, null: false
    t.boolean "opera", default: false, null: false
    t.boolean "vende", default: true, null: false
    t.boolean "ve_comissao_promotora", default: false, null: false
    t.boolean "gerencia_financeiro", default: false, null: false
    t.boolean "recebe_comissao_propria", default: true, null: false
    t.index ["e_empresa_id"], name: "index_users_on_e_empresa_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["g_status_user_id"], name: "index_users_on_g_status_user_id"
    t.index ["g_tipo_usuario_id"], name: "index_users_on_g_tipo_usuario_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "e_clientes", "e_empresas"
  add_foreign_key "e_clientes", "g_bairros"
  add_foreign_key "e_clientes", "g_bancos"
  add_foreign_key "e_clientes", "g_cidades"
  add_foreign_key "e_clientes", "g_cidades", column: "endereco_g_cidade_id"
  add_foreign_key "e_clientes", "g_estados"
  add_foreign_key "e_clientes", "g_orgaos"
  add_foreign_key "e_clientes", "g_sexos"
  add_foreign_key "e_clientes", "g_status_clientes"
  add_foreign_key "e_clientes", "g_tipo_beneficios"
  add_foreign_key "e_clientes_g_orgaos", "e_clientes"
  add_foreign_key "e_clientes_g_orgaos", "g_orgaos"
  add_foreign_key "e_contratos", "e_clientes"
  add_foreign_key "e_contratos", "e_empresas"
  add_foreign_key "e_contratos", "g_bancos"
  add_foreign_key "e_contratos", "g_margem_tipos"
  add_foreign_key "e_contratos", "g_orgaos"
  add_foreign_key "e_contratos", "g_promotoras"
  add_foreign_key "e_contratos", "g_status_contratos"
  add_foreign_key "e_contratos", "g_tipo_operacoes"
  add_foreign_key "e_contratos", "users"
  add_foreign_key "e_contratos", "users", column: "digitador_id"
  add_foreign_key "e_contratos", "users", column: "status_atualizado_por_id"
  add_foreign_key "e_empresas", "g_cidades"
  add_foreign_key "e_expedientes", "e_empresas"
  add_foreign_key "e_fechamento_itens", "e_contratos"
  add_foreign_key "e_fechamento_itens", "e_fechamentos"
  add_foreign_key "e_fechamento_itens", "e_movimentos_corretor", column: "e_movimento_corretor_id"
  add_foreign_key "e_fechamentos", "e_empresas"
  add_foreign_key "e_fechamentos", "users"
  add_foreign_key "e_fechamentos", "users", column: "criado_por_id"
  add_foreign_key "e_fechamentos", "users", column: "pago_por_id"
  add_foreign_key "e_historicos", "users"
  add_foreign_key "e_lote_itens", "e_lotes"
  add_foreign_key "e_lote_itens", "e_solicitacoes"
  add_foreign_key "e_lotes", "e_empresas"
  add_foreign_key "e_lotes", "g_orgaos"
  add_foreign_key "e_lotes", "users", column: "vendedor_id"
  add_foreign_key "e_metas", "e_empresas"
  add_foreign_key "e_metas", "users"
  add_foreign_key "e_modos_especiais", "e_empresas"
  add_foreign_key "e_modos_especiais", "users", column: "criado_por_id"
  add_foreign_key "e_modos_especiais", "users", column: "encerrado_por_id"
  add_foreign_key "e_movimentos_corretor", "e_contratos"
  add_foreign_key "e_movimentos_corretor", "e_empresas"
  add_foreign_key "e_movimentos_corretor", "users"
  add_foreign_key "e_movimentos_corretor", "users", column: "criado_por_id"
  add_foreign_key "e_ofertas", "e_solicitacoes"
  add_foreign_key "e_ofertas", "g_bancos"
  add_foreign_key "e_ofertas", "g_tipo_operacoes"
  add_foreign_key "e_ofertas", "users", column: "autor_id"
  add_foreign_key "e_operacoes", "e_contratos"
  add_foreign_key "e_operacoes", "e_ofertas"
  add_foreign_key "e_operacoes", "e_solicitacoes"
  add_foreign_key "e_operacoes", "g_bancos"
  add_foreign_key "e_operacoes", "g_orgaos"
  add_foreign_key "e_operacoes", "g_tipo_operacoes"
  add_foreign_key "e_pendencias", "e_contratos"
  add_foreign_key "e_pendencias", "e_operacoes"
  add_foreign_key "e_pendencias", "e_solicitacoes"
  add_foreign_key "e_pendencias", "users", column: "respondida_por_id"
  add_foreign_key "e_pendencias", "users", column: "solicitada_por_id"
  add_foreign_key "e_pendencias_bancarias", "e_contratos"
  add_foreign_key "e_pendencias_bancarias", "e_empresas"
  add_foreign_key "e_pendencias_bancarias", "users", column: "aberta_por_id"
  add_foreign_key "e_pendencias_bancarias", "users", column: "resolvida_por_id"
  add_foreign_key "e_pendencias_bancarias", "users", column: "responsavel_id"
  add_foreign_key "e_retornos", "e_empresas"
  add_foreign_key "e_retornos", "e_solicitacoes"
  add_foreign_key "e_retornos", "users", column: "criado_por_id"
  add_foreign_key "e_retornos", "users", column: "encerrado_por_id"
  add_foreign_key "e_retornos", "users", column: "responsavel_id"
  add_foreign_key "e_solicitacao_vinculos", "e_solicitacoes"
  add_foreign_key "e_solicitacoes", "e_clientes"
  add_foreign_key "e_solicitacoes", "e_empresas"
  add_foreign_key "e_solicitacoes", "e_lotes"
  add_foreign_key "e_solicitacoes", "e_solicitacoes", column: "origem_id"
  add_foreign_key "e_solicitacoes", "g_orgaos"
  add_foreign_key "e_solicitacoes", "users", column: "operador_id"
  add_foreign_key "e_solicitacoes", "users", column: "vendedor_id"
  add_foreign_key "e_solicitacoes_g_bancos", "e_solicitacoes"
  add_foreign_key "e_solicitacoes_g_bancos", "g_bancos"
  add_foreign_key "g_bairros", "g_cidades"
  add_foreign_key "g_cidades", "g_estados"
  add_foreign_key "users", "e_empresas"
  add_foreign_key "users", "g_status_users"
  add_foreign_key "users", "g_tipo_usuarios"
end
