Rails.application.routes.draw do
  devise_for :users
  resource :troca_senha, only: %i[edit update], controller: 'troca_senha', path: 'trocar-senha'

  root 'admin#index'
  get  'admin/index'
  get  'home/index'

  get 'municipios', to: 'municipios#index', defaults: { format: :json }

  # Rotas Scaffold
  resources :g_tipo_usuarios
  resources :g_sexos
  resources :g_estados
  resources :g_bairros
  resources :g_cidades
  resources :g_tipo_beneficios
  resources :g_tipos_beneficios
  resources :g_margem_tipos
  resources :g_orgaos
  resources :g_status_contratos
  resources :g_status_clientes
  resources :g_tipo_operacoes
  resources :g_bancos
  resources :g_status_users
  resources :e_contratos do
    member do
      get :pdf
      patch :atualizar_status
    end
    collection { get :andamento }
  end

  # Central de solicitações (ADR-001)
  resources :e_solicitacoes, path: 'solicitacoes', only: %i[index new create show] do
    collection do
      get :fila
      get :avisos, defaults: { format: :json }
    end
    member do
      get :pdf
      patch :assumir
      patch :devolver
      patch :responder
      patch :cancelar
    end
    resources :e_pendencias, path: 'correcoes', only: :create
  end
  resources :e_pendencias, path: 'correcoes', only: [] do
    member { patch :responder }
  end
  resources :e_operacoes, path: 'operacoes', only: [] do
    member { patch :digitar }
  end
  resources :e_empresas
  resources :e_clientes do
    collection { get :verificar_cpf, defaults: { format: :json } }
  end
  resources :e_metas
  resources :users, path: 'usuarios', except: %i[show destroy] do
    member { patch :alternar_status }
  end

  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get 'up' => 'rails/health#show', as: :rails_health_check
end
