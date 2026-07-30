class Expense < ApplicationRecord
  belongs_to :category

  validate :date_cannot_be_in_the_future

  private

  def date_cannot_be_in_the_future
    return if date.blank?

    # The server runs in UTC but clients can be up to UTC+14, so a client's
    # local "today" may already be tomorrow in UTC. Grace by 1 day so a
    # legitimate same-day submission near midnight UTC isn't rejected.
    errors.add(:date, "can't be in the future") if date > Date.current + 1.day
  end
end
