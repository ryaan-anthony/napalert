# It was saved from Google at sign-in and never shown.
class RemoveAvatarUrlFromUsers < ActiveRecord::Migration[8.1]
  def change = remove_column(:users, :avatar_url, :string)
end
