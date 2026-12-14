-- Ad impressions and clicks are only recorded for signed-in Ride BD users.
-- Public ad campaign reads remain available; event counters cannot be inflated anonymously.
revoke all on function public.rbd_record_ad_event_v1(uuid,text) from public, anon;
grant execute on function public.rbd_record_ad_event_v1(uuid,text) to authenticated;
