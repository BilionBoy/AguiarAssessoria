# frozen_string_literal: true

module PendenciasBancarias
  # A operação registra o que o banco pediu e quem resolve: o corretor (cliente) ou um operador (banco).
  module Abrir
    module_function

    def call(usuario:, contrato:, dados:)
      return ServiceResult.falha('Só a operação abre pendência bancária') unless usuario.operador?

      d = dados.to_h.symbolize_keys
      p = EPendenciaBancaria.new(e_empresa_id: contrato.e_empresa_id, e_contrato: contrato, aberta_por: usuario,
                                 motivo: d[:motivo], lado: d[:lado], detalhe: d[:detalhe].to_s.strip)
      p.responsavel = responsavel(p.lado, contrato, usuario, d[:responsavel_id])
      return ServiceResult.falha('O contrato não tem corretor para falar com o cliente', p) if p.lado == 'cliente' && p.responsavel.nil?
      return ServiceResult.falha(p.errors.full_messages.to_sentence, p) unless p.save

      EHistorico.registrar(contrato, usuario, 'pendencia_banco', "Pendência do banco: #{p.motivo_nome} (#{p.lado_nome.downcase}, com #{p.responsavel.primeiro_nome}) — #{p.detalhe}")
      ServiceResult.sucesso(p)
    end

    def responsavel(lado, contrato, usuario, escolhido_id)
      return contrato.user if lado == 'cliente'

      User.where(e_empresa_id: usuario.e_empresa_id).find_by(id: escolhido_id).then { |u| u&.operador? ? u : usuario }
    end
  end
end
