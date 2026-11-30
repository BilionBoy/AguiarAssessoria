# frozen_string_literal: true

module Bancos
  # Deixa os bancos iguais ao GBanco::CATALOGO no mesmo registro (contratos continuam ligados). Idempotente;
  # não apaga banco cadastrado pela tela.
  class Atualizar
    def self.call
      alterados = []
      GBanco.transaction do
        GBanco::CATALOGO.each do |codigo, nome|
          banco = codigo ? GBanco.find_or_initialize_by(codigo: codigo) : GBanco.find_or_initialize_by(nome_fantasia: nome)
          banco.nome_fantasia = nome
          next unless banco.changed?

          alterados << "#{banco.nome_fantasia_was || '(novo)'} -> #{nome}"
          banco.save!
        end
      end
      { alterados: alterados }
    end
  end
end
