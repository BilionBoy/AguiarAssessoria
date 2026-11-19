# frozen_string_literal: true

module Municipios
  # Busca de cidade por nome sem depender de acento ("ji parana" acha Ji-Paraná).
  # A lista fica na memória do processo e é refeita quando a tabela muda.
  class Busca
    LIMITE = 20

    class << self
      def por_nome(texto, sigla_uf: nil)
        termo = normalizar(texto)
        return [] if termo.size < 2

        achados = lista.select { |c| c[:chave].include?(termo) && (sigla_uf.blank? || c[:uf] == sigla_uf) }
        ordenados = achados.sort_by { |c| [c[:chave].start_with?(termo) ? 0 : 1, c[:chave].size] }
        ordenados.first(LIMITE).map { |c| c.except(:chave) }
      end

      def da_uf(g_estado_id)
        lista.select { |c| c[:estado_id] == g_estado_id.to_i }.map { |c| c.except(:chave) }
      end

      private

      def lista
        versao = GCidade.pick(Arel.sql('COUNT(*)'), Arel.sql('MAX(updated_at)'))
        return @lista if @versao == versao && @lista

        @versao = versao
        @lista = GCidade.joins(:g_estado).order(:nome_fantasia)
                        .pluck(:id, :nome_fantasia, 'g_estados.sigla', :g_estado_id)
                        .map do |id, nome, uf, estado_id|
                          { id: id, nome: nome, uf: uf, estado_id: estado_id, chave: normalizar(nome) }
                        end
      end

      def normalizar(texto)
        I18n.transliterate(texto.to_s).downcase.gsub(/[^a-z0-9 ]/, ' ').squeeze(' ').strip
      end
    end
  end
end
