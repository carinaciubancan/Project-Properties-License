class MeetingsController < ApplicationController
  before_action :set_meeting, only: %i[ show edit update destroy ]
  before_action :can_access?

  def can_access?
    @show_sidebar = true
    
  end
  # GET /meetings or /meetings.json
  def index
    @meetings = Meeting.where(account_id: current_account.id)
  end

  # GET /meetings/1 or /meetings/1.json
  def show
    start_date = params.fetch(:start_time, Date.today).to_date
    @meetings = Meeting.where(account_id: current_account.id)
  end

  # GET /meetings/new
  def new
    @meeting = Meeting.new
  end

  # GET /meetings/1/edit
  def edit
  end

  # POST /meetings or /meetings.json
  def create
    @meeting = Meeting.new(meeting_params)
    @meeting.account_id = current_account.id
    respond_to do |format|
      if @meeting.save
        format.html { redirect_to @meeting, notice: "Meeting was successfully created." }
        format.json { render :show, status: :created, location: @meeting }
        #----- Add meeting to Google Calendar -------
        service = Calendar.init_service 
        event_id = "meeting#{@meeting.id}"
        
        start_time = @meeting.start_time.strftime("%FT%H:%M:%S-00:00")
        #variable = @meeting.end_time + 1.day
        end_time = @meeting.end_time .strftime("%FT%H:%M:%S-00:00")
     
        event = Google::Apis::CalendarV3::Event.new(
          id: event_id,
          summary: "#{@meeting.name}",
          start: Google::Apis::CalendarV3::EventDateTime.new(
            date_time: start_time,
            time_zone: 'Europe/Bucharest'
          ),
          end: Google::Apis::CalendarV3::EventDateTime.new(
            date_time: end_time,
            time_zone: 'Europe/Bucharest'
          )
        )
        calendar_id = Account.find(@meeting.account_id).calendar_id
        service.insert_event(calendar_id, event)
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: @meeting.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /meetings/1 or /meetings/1.json
  def update
    respond_to do |format|
      if @meeting.update(meeting_params)
        service = Calendar.init_service 
        calendar_id = Account.find(@meeting.account_id).calendar_id
        event = service.get_event(calendar_id, "meeting#{@meeting.id}")
        event.summary = "#{@meeting.name}"
        event.start = Google::Apis::CalendarV3::EventDateTime.new(
          date_time: @meeting.start_time.strftime("%FT%H:%M:%S-00:00"),
          time_zone: 'Europe/Bucharest'
        )
        event.end = Google::Apis::CalendarV3::EventDateTime.new(
          date_time: @meeting.end_time.strftime("%FT%H:%M:%S-00:00"),
          time_zone: 'Europe/Bucharest'
        )
        result = service.update_event(calendar_id, "meeting#{@meeting.id}", event)
  
        format.html { redirect_to @meeting, notice: "Meeting was successfully updated." }
        format.json { render :show, status: :ok, location: @meeting }
      else
        format.html { render :edit, status: :unprocessable_entity }
        format.json { render json: @meeting.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /meetings/1 or /meetings/1.json
  def destroy
    @meeting.destroy
    service = Calendar.init_service 
    calendar_id = Account.find(@meeting.account_id).calendar_id
    result = service.delete_event(calendar_id, "meeting#{@meeting.id}")
    respond_to do |format|
      format.html { redirect_to meetings_url, notice: "Meeting was successfully destroyed." }
      format.json { head :no_content }
    end
  end

  

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_meeting
      @meeting = Meeting.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def meeting_params
      params.require(:meeting).permit(:name, :start_time, :end_time)
    end
end
