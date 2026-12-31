# frozen_string_literal: true

class GroupMembersController < ApplicationController
  include OrganizationScopedRedirect

  before_action :set_group_member, only: %i[update destroy]
  before_action :check_access, only: %i[update destroy]
  before_action :authenticate_user!

  # GET /group_members
  # GET /group_members.json
  # def index
  #   @group_members = GroupMember.all
  # end
  #
  # # GET /group_members/1
  # # GET /group_members/1.json
  # def show
  # end
  #
  # # GET /group_members/new
  # def new
  #   @group_member = GroupMember.new
  # end

  # GET /group_members/1/edit
  # def edit
  # end

  # POST /group_members
  # POST /group_members.json
  def create
    dummy = GroupMember.new
    dummy.group_id = group_member_params[:group_id]
    authorize dummy, :primary_mentor?

    @group = Group.find(group_member_params[:group_id])
    is_mentor = false
    is_mentor = group_member_params[:mentor] == "true" if group_member_params[:mentor]
    group_member_emails = group_member_params[:emails].grep(Devise.email_regexp)

    present_members = if is_mentor
                        User.where(id: @group.group_members.mentor.pluck(:user_id)).pluck(:email)
                      else
                        User.where(id: @group.group_members.pluck(:user_id)).pluck(:email)
                      end
    excluded_emails = [current_user&.email, @group.primary_mentor.email].compact
    newly_added = group_member_emails - present_members - excluded_emails
    newly_added.each do |email|
      email = email.strip
      user = User.find_by(email: email)
      if user.nil?
        PendingInvitation.where(group_id: @group.id, email: email).first_or_create
        # @group.pending_invitations.create(email:email)
      else
        ActiveRecord::Base.transaction do
          group_member = @group.group_members.find_or_initialize_by(user_id: user.id)
          group_member.mentor = true if is_mentor
          group_member.save!
          @group.add_member_to_organization(user)

          # group_member = @group.group_members.new
          # group_member.user_id = user.id
          # group_member.save
        end
      end
    end

    notice = Utils.mail_notice(group_member_params[:emails], group_member_emails, newly_added)

    respond_to do |format|
      format.html do
        redirect_to group_redirect_path(@group), notice: notice
      end
    end
    # redirect_to group_path(@group)
    # @group_member = GroupMember.new(group_member_params)
    #
    # respond_to do |format|
    #   if @group_member.save
    #     format.html { redirect_to group_path(@group_member.group), notice: 'Group member was successfully created.' }
    #     format.json { render :show, status: :created, location: @group_member }
    #   else
    #     format.html { render :new }
    #     format.json { render json: @group_member.errors, status: :unprocessable_content }
    #   end
    # end
  end

  # PATCH/PUT /group_members/1
  # PATCH/PUT /group_members/1.json
  # Only used to add or remove mentorship
  def update
    @group_member.update(group_member_update_params)
    respond_to do |format|
      format.html do
        redirect_to group_redirect_path(@group_member.group),
                    notice: "Group member was successfully updated."
      end
      format.json { head :no_content }
    end
  end

  # DELETE /group_members/1
  # DELETE /group_members/1.json
  def destroy
    @group_member.destroy
    respond_to do |format|
      format.html do
        redirect_to group_redirect_path(@group_member.group),
                    notice: "Group member was successfully removed."
      end
      format.json { head :no_content }
    end
  end

  private

    # Use callbacks to share common setup or constraints between actions.
    def set_group_member
      @group_member = GroupMember.find(params.expect(:id))
    end

    # Never trust parameters from the scary internet, only allow the white list through.
    def group_member_params
      params.expect(group_member: [:group_id, :user_id, :mentor, { emails: [] }])
    end

    # Using different params for update
    # Using group_member_params could result in changing the group_id
    # which would allow changing users of arbitrary groups since
    # the check_access happens before the group is changed and passes
    def group_member_update_params
      params.expect(group_member: [:mentor])
    end

    def check_access
      authorize @group_member, :primary_mentor?
    end
end
