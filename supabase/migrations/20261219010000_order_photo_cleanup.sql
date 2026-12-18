-- Allow a customer to remove an uploaded order photo if buat_order fails.
create policy "order-photos delete owner" on storage.objects for delete to authenticated
  using (
    bucket_id = 'order-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
