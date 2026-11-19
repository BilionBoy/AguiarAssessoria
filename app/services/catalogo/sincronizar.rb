# frozen_string_literal: true

module Catalogo
  # Deixa uma tabela de referência igual à lista do escritório (código => descrição). Idempotente.
  # Registro antigo sem código que corresponde a um item da lista (pelo nome antigo) vira esse item no
  # mesmo id, para quem já usa continuar ligado; o que ficar fora da lista só sai se ninguém usa.
  class Sincronizar
    def initialize(modelo, lista, nomes_antigos:, ids_em_uso:)
      @modelo = modelo
      @lista = lista
      @nomes_antigos = nomes_antigos
      @ids_em_uso = ids_em_uso
    end

    def call
      @modelo.transaction do
        @lista.each { |codigo, descricao| garantir(codigo, descricao) }
        em_uso = fora_da_lista.where(id: @ids_em_uso.call.compact)
        sem_uso = fora_da_lista.where.not(id: em_uso.select(:id))
        removidos = sem_uso.pluck(:descricao)
        sem_uso.delete_all
        { removidos: removidos, mantidos_em_uso: em_uso.pluck(:descricao) }
      end
    end

    private

    def garantir(codigo, descricao)
      registro = @modelo.find_by(codigo: codigo) || antigo(codigo) || @modelo.new
      registro.assign_attributes(codigo: codigo, descricao: descricao)
      registro.save! if registro.changed?
    end

    def antigo(codigo)
      nomes = Array(@nomes_antigos[codigo]).map { |n| chave(n) }
      @modelo.where(codigo: nil).detect { |r| nomes.include?(chave(r.descricao)) }
    end

    def fora_da_lista
      @modelo.where(codigo: nil).or(@modelo.where.not(codigo: @lista.keys))
    end

    def chave(texto)
      I18n.transliterate(texto.to_s).strip.downcase
    end
  end
end
