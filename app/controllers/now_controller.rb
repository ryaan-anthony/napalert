class NowController < ApplicationController
  def show
    @status = NowStatus.new(SleepLog.recent(baby))
  end

  # Polled by open pages, so a tap on one phone shows on the other. Doesn't read the flash, which would use it up.
  def version
    render plain: baby.version
  end
end
