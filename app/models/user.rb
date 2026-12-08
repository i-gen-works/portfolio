class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_many :researches, dependent: :destroy
  has_many :research_recipients, dependent: :destroy
  has_many :received_researches, through: :research_recipients, source: :research
  validates :user_code, presence: true, uniqueness: true
  validates :name, presence: true
end
