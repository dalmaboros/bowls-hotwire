class TickTickTask < ActiveRecord::Base
  belongs_to :scrap

  validates :external_id, presence: true, uniqueness: true
end
