# frozen_string_literal: true

module Convenios
  # Convênios iguais ao GOrgao::CATALOGO; o antigo "Estado" vira "Gov. RO" no mesmo registro.
  class Atualizar
    NOMES_ANTIGOS = { GOrgao::GOV_RO => %w[Estado], GOrgao::INSS => %w[INSS], GOrgao::FEDERAL => %w[Federal] }.freeze

    def self.call
      Catalogo::Sincronizar.new(
        GOrgao, GOrgao::CATALOGO,
        nomes_antigos: NOMES_ANTIGOS,
        ids_em_uso: lambda {
          ECliente.joins(:g_orgaos).distinct.pluck('g_orgaos.id') + EContrato.distinct.pluck(:g_orgao_id)
        }
      ).call
    end
  end
end
