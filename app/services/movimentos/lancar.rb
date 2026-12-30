# frozen_string_literal: true

module Movimentos
  # Lança estorno, adiantamento ou crédito de ajuste para um corretor (respostas 5 e 7).
  module Lancar
    module_function

    def call(usuario:, dados:)
      return ServiceResult.falha('Só o financeiro lança estorno e adiantamento') unless usuario.financeiro?

      mov = EMovimentoCorretor.new(dados.to_h.symbolize_keys.slice(:user_id, :tipo, :e_contrato_id, :valor, :data, :observacao, :comprovante))
      mov.assign_attributes(e_empresa_id: usuario.e_empresa_id, criado_por: usuario)
      mov.e_contrato = EContrato.find_by(e_empresa_id: usuario.e_empresa_id, id: mov.e_contrato_id) if mov.e_contrato_id
      return ServiceResult.falha(mov.errors.full_messages.to_sentence, mov) unless mov.save

      EHistorico.registrar(mov.e_contrato, usuario, 'estorno', "Estorno de #{ActiveSupport::NumberHelper.number_to_currency(mov.valor, unit: 'R$ ', separator: ',', delimiter: '.')} lançado para #{mov.user.primeiro_nome} (#{usuario.primeiro_nome})") if mov.estorno?
      ServiceResult.sucesso(mov)
    end

    # Cancela só o que ainda não entrou em fechamento; o registro fica, marcado como cancelado.
    def cancelar(usuario:, movimento:)
      return ServiceResult.falha('Só o financeiro cancela lançamento', movimento) unless usuario.financeiro?
      return ServiceResult.falha('Já entrou em fechamento: não dá para cancelar', movimento) if movimento.usado.positive?

      movimento.update!(cancelado_em: Time.current)
      ServiceResult.sucesso(movimento)
    end
  end
end
