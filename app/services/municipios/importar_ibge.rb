# frozen_string_literal: true

require 'csv'

module Municipios
  # Carrega os municípios do IBGE (db/seed_files/municipios_ibge.csv). Idempotente: casa primeiro pelo código do
  # IBGE e depois pelo nome sem acento dentro da UF, para os de Rondônia já cadastrados ganharem acento e código
  # sem trocar de id (clientes e empresas continuam apontando para o mesmo registro).
  class ImportarIbge
    ARQUIVO = Rails.root.join('db/seed_files/municipios_ibge.csv')

    def self.call
      new.call
    end

    def call
      estados = GEstado.all.index_by(&:sigla)
      existentes = GCidade.all.to_a
      por_codigo = existentes.index_by(&:codigo_ibge).except(nil)
      por_nome = existentes.index_by { |c| [c.g_estado_id, chave(c.nome_fantasia)] }
      agora = Time.current
      novos = []
      atualizados = 0

      CSV.foreach(ARQUIVO, headers: true) do |linha|
        estado = estados[linha['uf']] or next
        codigo = linha['codigo_ibge'].to_i
        cidade = por_codigo[codigo] || por_nome[[estado.id, chave(linha['nome'])]]

        if cidade
          next if cidade.codigo_ibge == codigo && cidade.nome_fantasia == linha['nome']

          cidade.update_columns(codigo_ibge: codigo, nome_fantasia: linha['nome'], updated_at: agora)
          atualizados += 1
        else
          novos << { nome_fantasia: linha['nome'], codigo_ibge: codigo, g_estado_id: estado.id,
                     created_at: agora, updated_at: agora }
        end
      end

      GCidade.insert_all(novos) if novos.any?
      { novos: novos.size, atualizados: atualizados, total: GCidade.count }
    end

    private

    def chave(nome)
      I18n.transliterate(nome.to_s).downcase.gsub(/[^a-z0-9]/, '')
    end
  end
end
