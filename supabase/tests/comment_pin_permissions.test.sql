begin;

select plan(2);

select ok(
  position(
    'p.owner_uid = v_uid'
    in pg_get_functiondef(
      'public.enforce_comment_update_permissions()'::regprocedure
    )
  ) > 0,
  'comment pin permission checks the actual post owner column'
);

select ok(
  position(
    'p.author_uid = v_uid'
    in pg_get_functiondef(
      'public.enforce_comment_update_permissions()'::regprocedure
    )
  ) = 0,
  'comment pin permission does not reference a nonexistent post author column'
);

select * from finish();

rollback;
