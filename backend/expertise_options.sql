-- Register the additional topics accepted by save_clinic_profile.
-- Keep existing topic names so saved requests and mentor matches stay valid.
insert into public.topics (name) values
  ('Web development'), ('App Dev'), ('Java Programming'), ('C# Programming'),
  ('C++ Programming'), ('Python Programming'), ('Machine Learning'),
  ('Intro to networking'), ('Troubleshooting'), ('Multimedia Arts'),
  ('Blender'), ('Hardware'), ('UI/UX'), ('Data Analyst'), ('Quality Assurance')
on conflict (name) do nothing;
