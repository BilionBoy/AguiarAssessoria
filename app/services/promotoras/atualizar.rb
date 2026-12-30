# frozen_string_literal: true

module Promotoras
  # Garante as promotoras do GPromotora::CATALOGO; idempotente e não mexe nas cadastradas pela tela.
  class Atualizar
    def self.call
      criadas = GPromotora::CATALOGO.reject { |nome| GPromotora.exists?(nome: nome) }
      criadas.each { |nome| GPromotora.create!(nome: nome) }
      { criadas: criadas }
    end
  end
end
