# frozen_string_literal: true

module PendenciasBancarias
  # Responsável responde (com anexo); a operação dá por resolvida. Tudo no histórico do contrato.
  module Atualizar
    module_function

    def responder(usuario:, pendencia:, resposta:, anexos: nil)
      return ServiceResult.falha('Esta pendência não está com você', pendencia) unless pendencia.pode_responder?(usuario)
      return ServiceResult.falha('Escreva a resposta', pendencia) if resposta.blank?

      pendencia.assign_attributes(resposta: resposta.strip, status: 'respondida', respondida_em: Time.current)
      Array(anexos).compact_blank.each { |a| pendencia.anexos.attach(a) }
      return ServiceResult.falha(pendencia.errors.full_messages.to_sentence, pendencia) unless pendencia.save

      EHistorico.registrar(pendencia.e_contrato, usuario, 'pendencia_banco', "Pendência do banco respondida: #{pendencia.resposta.truncate(120)} (#{usuario.primeiro_nome})")
      ServiceResult.sucesso(pendencia)
    end

    def resolver(usuario:, pendencia:)
      return ServiceResult.falha('Só a operação dá a pendência por resolvida', pendencia) unless pendencia.pode_resolver?(usuario)

      pendencia.update!(status: 'resolvida', resolvida_em: Time.current, resolvida_por: usuario)
      EHistorico.registrar(pendencia.e_contrato, usuario, 'pendencia_banco', "Pendência do banco resolvida: #{pendencia.motivo_nome} (#{usuario.primeiro_nome})")
      ServiceResult.sucesso(pendencia)
    end
  end
end
