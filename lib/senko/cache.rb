# frozen_string_literal: true

module Senko
  class Cache
    def initialize(max_size: 256)
      @store = {}
      @max_size = max_size
      @access_order = []
      @mutex = Mutex.new
    end

    def get(key)
      @mutex.synchronize do
        value = @store[key]
        touch(key) if value
        value
      end
    end

    def put(key, value)
      @mutex.synchronize do
        evict_lru if @store.size >= @max_size && !@store.key?(key)
        @store[key] = value
        touch(key)
      end
      value
    end

    def fetch(key)
      cached = get(key)
      return cached if cached

      put(key, yield)
    end

    def clear
      @mutex.synchronize do
        @store.clear
        @access_order.clear
      end
    end

    private

    def touch(key)
      @access_order.delete(key)
      @access_order << key
    end

    def evict_lru(count = [@max_size / 4, 1].max)
      count.times do
        key = @access_order.shift
        @store.delete(key) if key
      end
    end
  end
end
