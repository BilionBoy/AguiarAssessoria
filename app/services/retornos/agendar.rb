# frozen_string_literal: true

module Retornos
  # Agenda o retorno no pedido; o lembrete vai para o vendedor responsável (resposta 8).
  module Agendar
    module_function

    def call(usuario:, solicitacao:, agendado_para:, assunto:)
      return ServiceResult.falha('Só o vendedor do pedido ou a gestão agenda retorno') unless solicitacao.acompanha?(usuario)

      r = solicitacao.retornos.new(e_empresa_id: solicitacao.e_empresa_id, responsavel: solicitacao.vendedor, criado_por: usuario,
                                   agendado_para: Retornos.hora(agendado_para), assunto: assunto.to_s.strip)
      return ServiceResult.falha(r.errors.full_messages.to_sentence, r) unless r.save

      EHistorico.registrar(solicitacao, usuario, 'retorno', "Retorno agendado para #{Retornos.quando(r.agendado_para)}: #{r.assunto} (#{usuario.primeiro_nome})")
      ServiceResult.sucesso(r)
    end
  end

  module_function

  def hora(valor) = valor.is_a?(String) ? Time.zone.parse(valor) : valor
  def quando(hora) = I18n.l(hora, format: '%d/%m/%Y %H:%M')
end
