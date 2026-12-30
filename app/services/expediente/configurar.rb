# frozen_string_literal: true

module Expediente
  # Gestão ajusta o horário normal e liga ou encerra o modo especial.
  module Configurar
    module_function

    def salvar_normal(usuario:, dados:)
      return ServiceResult.falha('Só a gestão muda o horário') unless usuario.gestao?

      e = EExpediente.da_empresa(usuario.e_empresa_id)
      e.assign_attributes(dados.to_h.symbolize_keys.slice(:hora_inicio, :hora_fim, :sabado, :domingo))
      e.save ? ServiceResult.sucesso(e) : ServiceResult.falha(e.errors.full_messages.to_sentence, e)
    end

    def ativar_especial(usuario:, dados:)
      return ServiceResult.falha('Só a gestão liga o modo especial') unless usuario.gestao?

      d = dados.to_h.symbolize_keys
      m = EModoEspecial.new(e_empresa_id: usuario.e_empresa_id, criado_por: usuario, motivo: d[:motivo].to_s.strip,
                            g_orgao_ids: Array(d[:g_orgao_ids]).compact_blank.map(&:to_i), hora_inicio: d[:hora_inicio], hora_fim: d[:hora_fim],
                            sabado: d[:sabado] == '1', domingo: d[:domingo] == '1',
                            inicio_em: data(d[:inicio])&.beginning_of_day, fim_em: data(d[:fim])&.end_of_day)
      m.save ? ServiceResult.sucesso(m) : ServiceResult.falha(m.errors.full_messages.to_sentence, m)
    end

    def encerrar_especial(usuario:, modo:)
      return ServiceResult.falha('Só a gestão encerra o modo especial', modo) unless usuario.gestao? && modo.e_empresa_id == usuario.e_empresa_id

      modo.update!(encerrado_em: Time.current, encerrado_por: usuario)
      ServiceResult.sucesso(modo)
    end

    def data(valor)
      Date.iso8601(valor.to_s).in_time_zone
    rescue ArgumentError
      nil
    end
  end
end
