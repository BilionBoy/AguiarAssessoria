# frozen_string_literal: true

module Fechamentos
  # Monta o rascunho com as comissões e descontos escolhidos; trava contra uso em dobro (resposta 6).
  class Montar
    def self.call(**) = new(**).call

    def initialize(usuario:, corretor:, contrato_ids:, movimentos:, observacao: nil)
      @usuario = usuario
      @corretor = corretor
      @contrato_ids = Array(contrato_ids).compact_blank.map(&:to_i)
      @movimentos = movimentos.to_h.transform_keys(&:to_i).transform_values { |v| ValorMonetario.parse(v).to_d }.select { |_, v| v.positive? }
      @observacao = observacao
    end

    def call
      return ServiceResult.falha('Só o financeiro monta fechamento') unless @usuario.financeiro?
      return ServiceResult.falha('Escolha ao menos uma comissão ou um lançamento') if @contrato_ids.empty? && @movimentos.empty?

      fechamento = nil
      EFechamento.transaction do
        fechamento = EFechamento.create!(e_empresa_id: @usuario.e_empresa_id, user: @corretor, criado_por: @usuario, observacao: @observacao)
        incluir_comissoes(fechamento)
        incluir_movimentos(fechamento)
        fechamento.reload.recalcular_totais
        raise ActiveRecord::RecordInvalid, fechamento unless fechamento.save
      end
      ServiceResult.sucesso(fechamento)
    rescue ActiveRecord::RecordNotUnique
      ServiceResult.falha('Uma das comissões acabou de entrar em outro fechamento: confira e monte de novo')
    rescue ActiveRecord::RecordInvalid => e
      ServiceResult.falha(e.record.errors.full_messages.to_sentence)
    rescue ArgumentError => e
      ServiceResult.falha(e.message)
    end

    private

    def incluir_comissoes(fechamento)
      contratos = EContrato.where(e_empresa_id: @usuario.e_empresa_id, user_id: @corretor.id, id: @contrato_ids).elegiveis_para_fechamento.lock.to_a
      raise ArgumentError, 'Uma das comissões não está mais disponível: confira e monte de novo' if contratos.size != @contrato_ids.size

      contratos.each { |c| fechamento.itens.create!(tipo: 'comissao', e_contrato: c, valor: c.comissao_corretor) }
    end

    def incluir_movimentos(fechamento)
      @movimentos.each do |id, valor|
        mov = EMovimentoCorretor.ativos.where(e_empresa_id: @usuario.e_empresa_id, user_id: @corretor.id).lock.find(id)
        raise ArgumentError, "#{mov.descricao}: o valor passa do saldo (#{ActiveSupport::NumberHelper.number_to_currency(mov.saldo, unit: 'R$ ', separator: ',', delimiter: '.')})" if valor > mov.saldo

        fechamento.itens.create!(tipo: mov.tipo, e_movimento_corretor: mov, e_contrato_id: mov.e_contrato_id, valor: valor)
      end
    end
  end
end
