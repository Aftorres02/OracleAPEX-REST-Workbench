-- Disables comma delimited list of APEX applications
-- This is primarily used at the start of an APEX release process
-- Commit is applied at the end of this file. If not then the app won't be disabled for end users
-- 
-- Parameters
-- 1: Comma delimited list of application IDs. Ex: 100,200
--    IDs not installed yet (first install) are skipped.
--
--
prompt Disable APEX Application(s)
declare
  c_app_ids  constant varchar2(500) := '&1.';
  c_username constant varchar2(30)  := user;
begin
  -- Note if getting error "ORA_20987 to catch the error: ORA-20987: APEX - An API call has been prohibited."
  -- Change your Application Security Settings
  -- Shared Components > Security Attributes > Runtime API Usage:
  --  - Check "Modify This Application"

  -- Only apps that already exist: create_session fails on a missing app id
  for l_app in (
    select a.application_id                                as application_id
      from apex_applications a
     where a.application_id in (
             select to_number(trim(s.column_value))
               from table(apex_string.split(p_str => c_app_ids, p_sep => ',')) s
           )
  )
  loop

    apex_session.create_session(
        p_app_id                        => l_app.application_id
      , p_page_id                       => 1
      , p_username                      => c_username
    );

    apex_util.set_application_status(
        p_application_id                => l_app.application_id
      , p_application_status            => 'UNAVAILABLE'
      , p_unavailable_value             => 'Scheduled update of application.'
    );

    apex_session.detach;

  end loop;

  commit; -- Commit required to ensure the disabling of application is applied
end;
/
