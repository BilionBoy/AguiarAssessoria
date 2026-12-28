# frozen_string_literal: true

module Contratos
  # Lista do acompanhamento: em andamento por padrão, com filtros de proposta, banco, convênio, corretor, período e status.
  module Acompanhamento
    PARADA_EM_DIAS = 5

    module_function

    def call(empresa_id:, filtros:)
      escopo = EContrato.where(e_empresa_id: empresa_id)
                        .includes(:e_cliente, :g_banco, :g_orgao, :g_status_contrato, :g_tipo_operacao, :user, :digitador, :status_atualizado_por)
      proposta = filtros[:proposta].to_s.strip
      # Quem procura uma proposta pelo número quer achá-la em qualquer status.
      if proposta.present?
        escopo = escopo.where('e_contratos.numero_contrato ILIKE ?', "%#{EContrato.sanitize_sql_like(proposta)}%")
      else
        escopo = filtros[:status_id].present? ? escopo.where(g_status_contrato_id: filtros[:status_id]) : escopo.em_andamento
      end
      escopo = escopo.where(g_banco_id: filtros[:banco_id]) if filtros[:banco_id].present?
      escopo = escopo.where(g_orgao_id: filtros[:orgao_id]) if filtros[:orgao_id].present?
      escopo = escopo.where(user_id: filtros[:corretor_id]) if filtros[:corretor_id].present?
      escopo = escopo.where(data_cadastro: Date.parse(filtros[:de])..) if data?(filtros[:de])
      escopo = escopo.where(data_cadastro: ..Date.parse(filtros[:ate])) if data?(filtros[:ate])
      escopo.order(Arel.sql('COALESCE(e_contratos.status_atualizado_em, e_contratos.updated_at) ASC'))
    end

    def parada?(contrato)
      referencia = contrato.status_atualizado_em || contrato.updated_at
      !contrato.g_status_contrato&.codigo.in?(GStatusContrato::FINAIS) && referencia < PARADA_EM_DIAS.days.ago
    end

    def data?(valor)
      valor.present? && Date.parse(valor.to_s)
    rescue Date::Error
      false
    end
  end
end
