import {describe,it,expect} from 'vitest';
import {readFileSync,readdirSync} from 'node:fs';
import {resolve} from 'node:path';
const dir=resolve(process.cwd(),'supabase/migrations');
const sql=readdirSync(dir).filter(f=>f.endsWith('.sql')).sort().map(f=>readFileSync(resolve(dir,f),'utf8')).join('\n');
describe('tenant isolation migration guard',()=>{
 it('defines membership helpers and row level security',()=>{
  expect(sql).toContain('public.is_member');
  expect(sql).toContain('public.has_role');
  expect(sql).toContain('ENABLE ROW LEVEL SECURITY');
 });
 it('restricts proposal and pitch rows by organization membership',()=>{
  expect(sql).toContain('public.is_member(organization_id)');
  expect(sql).toContain('public.has_role(organization_id');
  expect(sql).toContain('proposals_member_select');
  expect(sql).toContain('pitches_member');
 });
 it('keeps platform admin tables behind service role',()=>{
  expect(sql).toContain('admin_users_service_only');
  expect(sql).toContain('control_events_service_only');
 });
});
