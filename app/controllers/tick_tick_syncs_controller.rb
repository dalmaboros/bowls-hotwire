class TickTickSyncsController < ApplicationController
  before_action :authenticate_user!

  def create
    bowl = current_user.bowls.tick_tick_today.find(params[:bowl_id])
    result = TickTickSync.new(bowl:).call

    flash[:alert] = "Couldn't sync from TickTick: #{result.error}" unless result.ok?
    redirect_to bowl
  rescue ActiveRecord::RecordNotFound
    flash[:notice] = "bowl #{params[:bowl_id]} not found"
    redirect_to bowls_path
  rescue ActiveRecord::RecordInvalid => e
    flash[:alert] = "Couldn't sync from TickTick: #{e.message}"
    redirect_to bowl
  end
end
