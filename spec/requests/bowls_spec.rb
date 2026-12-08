require "rails_helper"

RSpec.describe "Bowls" do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:bowl) { create(:bowl, user:) }
  let(:other_users_bowl) { create(:bowl, user: other_user) }

  context "when signed out" do
    it "redirects to the home page" do
      get bowls_path
      expect(response).to redirect_to(root_path)
    end
  end

  context "when signed in" do
    before { sign_in user }

    describe "GET /bowls.json" do
      before do
        bowl
        other_users_bowl
        get bowls_path(format: :json)
      end

      it "lists only the user's own bowls" do
        expect(response.parsed_body.pluck("id")).to eq([bowl.id])
      end
    end

    describe "POST /bowls" do
      it "creates a bowl and shows it" do
        post bowls_path, params: { bowl: { name: "Chill", user_id: user.id } }
        expect(response).to redirect_to(bowl_path(user.bowls.find_by!(name: "Chill")))
      end

      it "ignores a user_id for someone else" do
        pending "bowl_params permits :user_id, so a forged form can create bowls for other users"
        post bowls_path, params: { bowl: { name: "Chill", user_id: other_user.id } }
        expect(other_user.bowls).to be_empty
      end
    end

    describe "GET /bowls/:id" do
      it "shows the user's own bowl" do
        get bowl_path(bowl)
        expect(response.body).to have_css("h2.bowl-name", exact_text: bowl.name)
      end

      it "redirects away from someone else's bowl" do
        get bowl_path(other_users_bowl)
        expect(response).to redirect_to(bowls_path)
      end
    end

    describe "PATCH /bowls/:id" do
      let(:scraps_attributes) do
        { "0" => { description: "Skateboard", user_id: user.id, bowl_scraps_attributes: { "0" => { priority: "" } } } }
      end

      it "adds a scrap to the bowl" do
        patch bowl_path(bowl, format: :json), params: { bowl: { scraps_attributes: } }
        expect(bowl.scraps.pluck(:description)).to eq(["Skateboard"])
      end

      it "re-renders the form when the bowl is invalid" do
        pending "update calls errors.keys, which Rails 7 removed, so invalid updates raise"
        patch bowl_path(bowl), params: { bowl: { name: "" } }
        expect(response).to have_http_status(:ok)
      end
    end

    describe "DELETE /bowls/:id" do
      it "deletes the user's own bowl" do
        delete bowl_path(bowl)
        expect(Bowl.exists?(bowl.id)).to be(false)
      end
    end

    describe "DELETE /bowls/:bowl_id/scraps/:id" do
      let(:bowl_scrap) { create(:bowl_scrap, bowl:) }
      let(:other_users_bowl_scrap) { create(:bowl_scrap, bowl: other_users_bowl) }

      it "takes the scrap out of the user's own bowl" do
        delete "/bowls/#{bowl.id}/scraps/#{bowl_scrap.scrap_id}"
        expect(bowl.scraps).to be_empty
      end

      it "leaves someone else's bowl alone" do
        pending "remove_scrap_from_bowl never checks who owns the bowl"
        delete "/bowls/#{other_users_bowl.id}/scraps/#{other_users_bowl_scrap.scrap_id}"
        expect(other_users_bowl.scraps).to contain_exactly(other_users_bowl_scrap.scrap)
      end
    end
  end
end
