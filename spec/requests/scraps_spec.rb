require "rails_helper"

RSpec.describe "Scraps" do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:scrap) { create(:scrap, user:) }
  let(:other_users_scrap) { create(:scrap, user: other_user) }
  let(:bowl) { create(:bowl, user:) }

  context "when signed out" do
    it "redirects to the home page" do
      get scraps_path
      expect(response).to redirect_to(root_path)
    end
  end

  context "when signed in" do
    before { sign_in user }

    describe "GET /scraps" do
      before do
        scrap
        other_users_scrap
        get scraps_path
      end

      it "lists the user's scraps" do
        expect(response.body).to have_link("(edit)", href: edit_scrap_path(scrap))
      end

      it "hides other users' scraps" do
        expect(response.body).to have_no_link(href: edit_scrap_path(other_users_scrap))
      end
    end

    describe "GET /scraps/:id" do
      it "shows the user's own scrap" do
        get scrap_path(scrap)
        expect(response.body).to have_css("h2.scrap-h2", exact_text: "\"#{scrap.description}\"")
      end

      it "redirects away from someone else's scrap" do
        get scrap_path(other_users_scrap)
        expect(response).to redirect_to(scraps_path)
      end
    end

    describe "GET /bowls/:bowl_id/scraps/:id" do
      before { create(:bowl_scrap, bowl:, scrap:) }

      it "shows a scrap pulled from the user's bowl" do
        get bowl_scrap_path(bowl, scrap)
        expect(response.body).to have_css("h2.scrap-h2", exact_text: "\"#{scrap.description}\"")
      end

      it "redirects away from someone else's scrap requested through the user's bowl" do
        get bowl_scrap_path(bowl, other_users_scrap)
        expect(response).to redirect_to(scraps_path)
      end
    end

    describe "GET /scraps/:id/edit" do
      it "redirects away from someone else's scrap" do
        get edit_scrap_path(other_users_scrap)
        expect(response).to redirect_to(scraps_path)
      end
    end

    describe "GET /bowls/:bowl_id/scraps/:id/edit" do
      it "redirects away from someone else's scrap requested through the user's bowl" do
        pending "edit doesn't return after its ownership redirect, so it redirects twice and raises"
        get edit_bowl_scrap_path(bowl, other_users_scrap)
        expect(response).to redirect_to(scraps_path)
      end
    end

    describe "POST /scraps" do
      it "creates a scrap and shows it" do
        skip "create calls binding.pry, which halts the request in development and test"
        post scraps_path, params: { scrap: { description: "Skateboard" } }
        expect(response).to redirect_to(scrap_path(user.scraps.find_by!(description: "Skateboard")))
      end
    end

    describe "PATCH /scraps/:id" do
      it "updates the user's own scrap" do
        patch scrap_path(scrap), params: { scrap: { description: "Draw" } }
        expect(scrap.reload.description).to eq("Draw")
      end

      it "leaves someone else's scrap alone" do
        pending "update never checks who owns the scrap"
        patch scrap_path(other_users_scrap), params: { scrap: { description: "Draw" } }
        expect(other_users_scrap.reload.description).not_to eq("Draw")
      end
    end

    describe "DELETE /scraps/:id" do
      it "deletes the user's own scrap" do
        delete scrap_path(scrap)
        expect(Scrap.exists?(scrap.id)).to be(false)
      end

      it "leaves someone else's scrap alone" do
        pending "destroy never checks who owns the scrap"
        delete scrap_path(other_users_scrap)
        expect(Scrap.exists?(other_users_scrap.id)).to be(true)
      end
    end
  end
end
