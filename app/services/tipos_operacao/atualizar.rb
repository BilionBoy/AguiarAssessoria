# frozen_string_literal: true

module TiposOperacao
  # Tipos de operação iguais ao GTipoOperacao::CATALOGO; "Novo contrato" vira "Novo" no mesmo registro.
  class Atualizar
    NOMES_ANTIGOS = {
      'novo' => ['Novo contrato'],
      'refinanciamento' => ['Refinanciamento'],
      'cartao_beneficio' => ['Cartao beneficio'],
      'portabilidade' => ['Portabilidade']
    }.freeze

    def self.call
      Catalogo::Sincronizar.new(
        GTipoOperacao, GTipoOperacao::CATALOGO,
        nomes_antigos: NOMES_ANTIGOS,
        ids_em_uso: -> { EContrato.distinct.pluck(:g_tipo_operacao_id) }
      ).call
    end
  end
end
