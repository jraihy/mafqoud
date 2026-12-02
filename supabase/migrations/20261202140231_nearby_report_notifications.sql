create or replace function public.notify_nearby_report()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  nearby_profile record;
  distance_km double precision;
begin
  if new.latitude is null
    or new.longitude is null
    or new.latitude not between -90 and 90
    or new.longitude not between -180 and 180 then
    return new;
  end if;

  for nearby_profile in
    select p.id, p.home_latitude, p.home_longitude, p.notify_radius_km
    from public.profiles p
    where p.nearby_alerts_enabled
      and p.id <> new.owner_uid
      and p.home_latitude between -90 and 90
      and p.home_longitude between -180 and 180
  loop
    distance_km := 6371 * 2 * asin(sqrt(least(
      1::double precision,
      greatest(
        0::double precision,
        sin(radians((nearby_profile.home_latitude - new.latitude) / 2)) ^ 2
        + cos(radians(new.latitude))
          * cos(radians(nearby_profile.home_latitude))
          * sin(radians((nearby_profile.home_longitude - new.longitude) / 2)) ^ 2
      )
    )));

    if distance_km <= nearby_profile.notify_radius_km then
      insert into public.notifications (
        id, user_id, type, title, body, report_id, data, dedupe_key
      )
      values (
        'nearby_' || new.id || '_' || nearby_profile.id::text,
        nearby_profile.id,
        'nearby_report',
        'بلاغ جديد بالقرب منك',
        coalesce(nullif(new.title, ''), 'بلاغ جديد')
          || case
            when distance_km < 1
              then ' - على بعد ' || round(distance_km * 1000)::text || ' متر'
            else ' - على بعد ' || round(distance_km::numeric, 1)::text || ' كم'
          end,
        new.id,
        jsonb_build_object(
          'type', 'post',
          'postId', new.id,
          'distanceKm', round(distance_km::numeric, 2)
        ),
        'nearby_' || new.id || '_' || nearby_profile.id::text
      )
      on conflict (dedupe_key) do nothing;
    end if;
  end loop;

  return new;
end;
$$;

revoke all on function public.notify_nearby_report() from public, anon, authenticated;

create trigger notify_nearby_report
  after insert on public.posts
  for each row
  when (
    new.audience = 'public'
    and new.latitude is not null
    and new.longitude is not null
  )
  execute function public.notify_nearby_report();