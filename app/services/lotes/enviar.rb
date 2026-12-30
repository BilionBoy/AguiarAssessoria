# frozen_string_literal: true

module Lotes
  # Passo 3: cada linha pronta vira um pedido na fila; o que falhar fica marcado para resolver depois.
  module Enviar
    module_function

    def call(usuario:, lote:)
      return ServiceResult.falha('Este lote não é seu', lote) unless lote.vendedor_id == usuario.id || usuario.gestao?

      enviados = 0
      lote.with_lock do
        lote.itens.where.not(status: 'enviado').find_each do |item|
          next unless Conferir.call(item).status == 'pronto'

          r = Solicitacoes::Abrir.call(usuario: lote.vendedor, cpf: item.cpf, nome: item.nome, atributos: atributos(lote, item))
          if r.ok?
            item.update!(status: 'enviado', e_solicitacao: r.registro, mensagem: nil)
            enviados += 1
          else
            item.update!(status: 'erro', mensagem: r.erro.to_s.truncate(250))
          end
        end
      end
      ServiceResult.sucesso(enviados)
    end

    def atributos(lote, item)
      { tipo: ESolicitacao::SIMULACAO, g_orgao_id: lote.g_orgao_id, observacao: lote.observacao, e_lote_id: lote.id,
        vinculos_attributes: { '0' => { identificador: item.identificador, especie: item.especie } } }
    end

    # Corrige nome, matrícula ou espécie de uma linha e confere de novo.
    def corrigir(usuario:, item:, dados:)
      return ServiceResult.falha('Este lote não é seu', item) unless item.e_lote.vendedor_id == usuario.id || usuario.gestao?
      return ServiceResult.falha('Esta linha já foi para a fila', item) if item.enviado?

      d = dados.to_h.symbolize_keys
      item.assign_attributes(nome: d[:nome].to_s.strip.upcase.presence, identificador: d[:identificador].to_s.strip.presence, especie: d[:especie].to_s.strip.presence)
      Conferir.call(item).save!
      ServiceResult.sucesso(item)
    end
  end
end
