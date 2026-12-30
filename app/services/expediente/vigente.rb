# frozen_string_literal: true

module Expediente
  # Diz se agora é horário de trabalho: o modo especial vigente vale para os convênios dele, senão vale o normal.
  module Vigente
    module_function

    def aberto?(empresa_id:, g_orgao_id: nil, agora: Time.current)
      regra = regra(empresa_id, g_orgao_id, agora)
      dia_ok = case agora.wday when 6 then regra.sabado when 0 then regra.domingo else true end
      dia_ok && agora.strftime('%H:%M') >= regra.hora_inicio && agora.strftime('%H:%M') < regra.hora_fim
    end

    def regra(empresa_id, g_orgao_id, agora)
      especial = EModoEspecial.vigentes(agora).where(e_empresa_id: empresa_id).recentes.find { |m| m.vale_para?(g_orgao_id) || g_orgao_id.nil? }
      especial || EExpediente.da_empresa(empresa_id)
    end

    # Texto curto do horário: "Seg a sex, 08:00 às 19:00" (+ sábado/domingo se houver).
    def texto(regra)
      dias = ['Seg a sex', ('sáb' if regra.sabado), ('dom' if regra.domingo)].compact.join(', ').sub(/, ([^,]*)\z/, ' e \1')
      "#{dias}, #{regra.hora_inicio} às #{regra.hora_fim}"
    end
  end
end
