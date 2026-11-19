# frozen_string_literal: true

module Convenios
  # Deixa a tabela de convênios igual ao GOrgao::CATALOGO. Idempotente. O antigo "Estado" vira "Gov. RO"
  # no mesmo registro, para clientes e propostas continuarem ligados; convênio fora da lista só sai se
  # ninguém usa.
  class Atualizar
    NOMES_ANTIGOS = { GOrgao::GOV_RO => %w[estado], GOrgao::INSS => %w[inss], GOrgao::FEDERAL => %w[federal] }.freeze

    def self.call
      new.call
    end

    def call
      GOrgao.transaction do
        GOrgao::CATALOGO.each { |codigo, descricao| garantir(codigo, descricao) }
        { removidos: remover_fora_da_lista, mantidos_em_uso: em_uso_fora_da_lista.pluck(:descricao) }
      end
    end

    private

    def garantir(codigo, descricao)
      orgao = GOrgao.find_by(codigo: codigo) || antigo(codigo) || GOrgao.new
      orgao.assign_attributes(codigo: codigo, descricao: descricao)
      orgao.save! if orgao.changed?
    end

    def antigo(codigo)
      nomes = NOMES_ANTIGOS.fetch(codigo, [])
      GOrgao.where(codigo: nil).detect { |o| nomes.include?(o.descricao.to_s.strip.downcase) }
    end

    def fora_da_lista
      GOrgao.where(codigo: nil).or(GOrgao.where.not(codigo: GOrgao::CATALOGO.keys))
    end

    def em_uso_fora_da_lista
      ids_em_uso = ECliente.joins(:g_orgaos).distinct.pluck('g_orgaos.id') + EContrato.distinct.pluck(:g_orgao_id)
      fora_da_lista.where(id: ids_em_uso.compact)
    end

    def remover_fora_da_lista
      sem_uso = fora_da_lista.where.not(id: em_uso_fora_da_lista.select(:id))
      nomes = sem_uso.pluck(:descricao)
      sem_uso.delete_all
      nomes
    end
  end
end
