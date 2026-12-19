# frozen_string_literal: true

module Solicitacoes
  # Monta o PDF da simulação respondida para o cliente final: sem dado interno, CPF mascarado.
  class PdfOferta
    # O wkhtmltopdf do Debian (Qt sem patch) encolhe a página; o zoom devolve a largura A4.
    def self.escala
      @escala ||= `#{WickedPdf.config[:exe_path]} --version 2>&1`.include?('patched qt') ? 1 : 1.255
    end

    def self.call(solicitacao, oferta_id: nil) = new(solicitacao, oferta_id).call

    def initialize(solicitacao, oferta_id)
      @solicitacao = solicitacao
      @oferta_id = oferta_id
    end

    def call
      ofertas = @solicitacao.ofertas.includes(:g_banco, :g_tipo_operacao).order(:id)
      ofertas = ofertas.where(id: @oferta_id) if @oferta_id.present?
      return ServiceResult.falha('Esta simulação ainda não tem oferta para enviar') if ofertas.empty?

      html = ApplicationController.render(template: 'e_solicitacoes/pdf', layout: false,
                                          assigns: { solicitacao: @solicitacao, ofertas: ofertas, escala: self.class.escala })
      arquivo = WickedPdf.new.pdf_from_string(html, page_size: 'A4', margin: { top: 0, bottom: 0, left: 0, right: 0 },
                                                    enable_local_file_access: true, disable_smart_shrinking: true)
      ServiceResult.sucesso({ arquivo: arquivo, nome: nome_do_arquivo })
    end

    private

    def nome_do_arquivo
      primeiro = @solicitacao.e_cliente.nome_completo.split.first.to_s.parameterize
      "simulacao-#{@solicitacao.numero}-#{primeiro}.pdf"
    end
  end
end
