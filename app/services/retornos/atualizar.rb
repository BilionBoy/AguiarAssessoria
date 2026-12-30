# frozen_string_literal: true

module Retornos
  # Reagenda, conclui ou cancela; tudo fica no histórico do pedido.
  module Atualizar
    module_function

    ACOES = %w[reagendar concluir cancelar].freeze

    def call(usuario:, retorno:, acao:, agendado_para: nil, resultado: nil)
      return ServiceResult.falha('Este retorno não é seu', retorno) unless retorno.pode_mexer?(usuario)
      return ServiceResult.falha('Este retorno já foi encerrado', retorno) unless retorno.pendente?
      return ServiceResult.falha('Ação desconhecida', retorno) unless ACOES.include?(acao)

      antes = retorno.agendado_para
      if acao == 'reagendar'
        retorno.agendado_para = Retornos.hora(agendado_para)
        retorno.errors.add(:agendado_para, 'é obrigatório') if retorno.agendado_para.nil?
      else
        retorno.assign_attributes(status: acao == 'concluir' ? 'concluido' : 'cancelado', resultado: resultado.to_s.strip.presence,
                                  encerrado_em: Time.current, encerrado_por: usuario)
      end
      return ServiceResult.falha(retorno.errors.full_messages.to_sentence, retorno) if retorno.errors.any? || !retorno.save

      EHistorico.registrar(retorno.e_solicitacao, usuario, 'retorno', descricao(retorno, acao, antes, usuario))
      ServiceResult.sucesso(retorno)
    end

    def descricao(retorno, acao, antes, usuario)
      texto = case acao
              when 'reagendar' then "Retorno reagendado: #{Retornos.quando(antes)} → #{Retornos.quando(retorno.agendado_para)}"
              when 'concluir' then "Retorno feito: #{retorno.assunto}"
              else "Retorno cancelado: #{retorno.assunto}"
              end
      texto += " — #{retorno.resultado}" if retorno.resultado.present?
      "#{texto} (#{usuario.primeiro_nome})"
    end
  end
end
