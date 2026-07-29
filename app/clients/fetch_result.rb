class FetchResult
  attr_reader :data, :error

  def self.success(data)
    new(data:, error: nil)
  end

  def self.failure(error)
    new(data: nil, error:)
  end

  def initialize(data:, error:)
    @data = data
    @error = error
  end

  def ok?
    error.nil?
  end
end
