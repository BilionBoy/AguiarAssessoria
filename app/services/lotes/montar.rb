# frozen_string_literal: true

module Lotes
  # Passo 1: lê as linhas coladas (CPF; nome; matrícula; espécie), tira repetidos e confere cada uma.
  module Montar
    module_function

    SEPARADOR = /[;\t|,]/
    MAXIMO = 200

    def call(usuario:, g_orgao_id:, texto:, observacao: nil)
      return ServiceResult.falha('Só quem vende monta lote') unless usuario.vende? || usuario.gestao?

      orgao = GOrgao.find_by(id: g_orgao_id)
      return ServiceResult.falha('Escolha o convênio') unless orgao
      return ServiceResult.falha("#{orgao.descricao} pede telefone, nascimento ou bancos: abra pelo pedido individual") unless Lotes.aceita?(orgao)

      linhas = ler(texto)
      return ServiceResult.falha('Cole ao menos um CPF') if linhas.empty?
      return ServiceResult.falha("Até #{MAXIMO} CPFs por lote") if linhas.size > MAXIMO

      lote = ELote.transaction do
        l = ELote.create!(e_empresa_id: usuario.e_empresa_id, vendedor: usuario, g_orgao: orgao, observacao: observacao.to_s.strip.presence)
        linhas.each { |d| Conferir.call(l.itens.new(d)).save! }
        l
      end
      ServiceResult.sucesso(lote)
    end

    # Cada linha vira {linha, cpf, nome, identificador, especie}; CPF repetido na lista fica só a primeira vez.
    def ler(texto)
      vistos = {}
      texto.to_s.lines.each_with_index.filter_map do |bruta, i|
        partes = bruta.strip.split(SEPARADOR).map(&:strip)
        next if partes.first.blank?

        cpf = DocumentoPessoal.digitos(partes[0])
        cpf = cpf.rjust(11, '0') if cpf.size.between?(9, 10)
        next if vistos[cpf]

        vistos[cpf] = true
        { linha: i + 1, cpf: cpf, nome: partes[1].presence&.upcase, identificador: partes[2].presence, especie: partes[3].presence }
      end
    end
  end
end
