# frozen_string_literal: true

module StatusContrato
  # Status de contrato iguais ao GStatusContrato::CATALOGO, aproveitando os registros antigos pelo nome.
  class Atualizar
    NOMES_ANTIGOS = {
      'em_analise' => ['Em analise', 'Em análise'], 'pago' => ['Pago'], 'reprovado' => ['Reprovado'],
      'cancelado' => ['Cancelado'], 'pendente' => ['Pendente'], 'aprovado' => ['Aprovado']
    }.freeze

    def self.call
      Catalogo::Sincronizar.new(
        GStatusContrato, GStatusContrato::CATALOGO,
        nomes_antigos: NOMES_ANTIGOS,
        ids_em_uso: -> { EContrato.distinct.pluck(:g_status_contrato_id) }
      ).call
    end
  end
end
