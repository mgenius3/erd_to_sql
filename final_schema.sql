CREATE TABLE `users` (
  `id` INT  AUTO_INCREMENT,
  `first_name` VARCHAR(100)  NOT NULL,
  `last_name` VARCHAR(100)  NOT NULL,
  `email` VARCHAR(255)  NOT NULL UNIQUE,
  `password_hash` VARCHAR(255)  NOT NULL,
  `role` ENUM('executive
    manager
    coordinator
    platform_owner') NOT NULL,
  `proceed_intent` VARCHAR(20)  NOT NULL,
  `email_verified` BOOLEAN  DEFAULT 0,
  `organisation_id` INT,
  `created_at` TIMESTAMP  DEFAULT now(),
  PRIMARY KEY (`id`)
);

CREATE TABLE `organisations` (
  `id` INT  AUTO_INCREMENT,
  `name` VARCHAR(255)  NOT NULL,
  `sector_type` ENUM('care_home
    residential_care
    domiciliary_care') NOT NULL,
  `total_staffing_size` INT  NOT NULL,
  `size_of_residence` INT  NOT NULL,
  `avg_care_hours_per_week` DECIMAL(10,2)  NOT NULL,
  `country` VARCHAR(100)  NOT NULL,
  `reporting_cycle` ENUM  NOT NULL,
  `invite_code` VARCHAR(10)  UNIQUE,
  `created_by` INT  NOT NULL,
  `created_at` TIMESTAMP  DEFAULT now(),
  PRIMARY KEY (`id`)
);

CREATE TABLE `sites` (
  `id` INT  AUTO_INCREMENT,
  `organisation_id` INT  NOT NULL,
  `name` VARCHAR(255)  NOT NULL,
  `site_type` ENUM  NOT NULL,
  `location` VARCHAR(255)  NOT NULL,
  `has_internal_units` BOOLEAN  DEFAULT 0,
  `created_at` TIMESTAMP  DEFAULT now(),
  PRIMARY KEY (`id`)
);

CREATE TABLE `units` (
  `id` INT  AUTO_INCREMENT,
  `site_id` INT  NOT NULL,
  `name` VARCHAR(255)  NOT NULL,
  `min_capacity` INT  DEFAULT 0,
  `max_capacity` INT  DEFAULT 0,
  `created_at` TIMESTAMP  DEFAULT now(),
  PRIMARY KEY (`id`)
);

CREATE TABLE `audit_logs` (
  `id` INT  AUTO_INCREMENT,
  `organisation_id` INT  NOT NULL,
  `site_id` INT,
  `unit_id` INT,
  `actor_user_id` INT,
  `category` VARCHAR(40)  NOT NULL,
  `action_type` VARCHAR(80)  NOT NULL,
  `entity_type` VARCHAR(80)  NOT NULL,
  `entity_id` INT,
  `message` TEXT  NOT NULL,
  `metadata_json` JSON,
  `created_at` TIMESTAMP  DEFAULT now(),
  PRIMARY KEY (`id`)
);

CREATE TABLE `team_invitations` (
  `id` INT  AUTO_INCREMENT,
  `organisation_id` INT  NOT NULL,
  `invited_by` INT  NOT NULL,
  `email` VARCHAR(255)  NOT NULL,
  `role` ENUM  NOT NULL,
  `token` VARCHAR(255)  NOT NULL UNIQUE,
  `status` ENUM  DEFAULT 'pending',
  `created_at` TIMESTAMP  DEFAULT now(),
  `site_ids_json` JSON,
  `unit_ids_json` JSON,
  PRIMARY KEY (`id`)
);

CREATE TABLE `unit_assignments` (
  `id` INT  AUTO_INCREMENT,
  `user_id` INT  NOT NULL,
  `unit_id` INT  NOT NULL,
  `site_id` INT  NOT NULL,
  `assigned_by` INT  NOT NULL,
  `created_at` TIMESTAMP  DEFAULT now(),
  PRIMARY KEY (`id`)
);

ALTER TABLE `users` ADD CONSTRAINT `fk_users_organisation_id` FOREIGN KEY (`organisation_id`) REFERENCES `organisations` (`id`) ON DELETE SET NULL;
ALTER TABLE `organisations` ADD CONSTRAINT `fk_organisations_created_by` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE CASCADE;
ALTER TABLE `sites` ADD CONSTRAINT `fk_sites_organisation_id` FOREIGN KEY (`organisation_id`) REFERENCES `organisations` (`id`) ON DELETE CASCADE;
ALTER TABLE `units` ADD CONSTRAINT `fk_units_site_id` FOREIGN KEY (`site_id`) REFERENCES `sites` (`id`) ON DELETE CASCADE;
ALTER TABLE `audit_logs` ADD CONSTRAINT `fk_audit_logs_organisation_id` FOREIGN KEY (`organisation_id`) REFERENCES `organisations` (`id`) ON DELETE CASCADE;
ALTER TABLE `audit_logs` ADD CONSTRAINT `fk_audit_logs_site_id` FOREIGN KEY (`site_id`) REFERENCES `sites` (`id`) ON DELETE SET NULL;
ALTER TABLE `audit_logs` ADD CONSTRAINT `fk_audit_logs_unit_id` FOREIGN KEY (`unit_id`) REFERENCES `units` (`id`) ON DELETE SET NULL;
ALTER TABLE `audit_logs` ADD CONSTRAINT `fk_audit_logs_actor_user_id` FOREIGN KEY (`actor_user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;
ALTER TABLE `team_invitations` ADD CONSTRAINT `fk_team_invitations_organisation_id` FOREIGN KEY (`organisation_id`) REFERENCES `organisations` (`id`) ON DELETE CASCADE;
ALTER TABLE `team_invitations` ADD CONSTRAINT `fk_team_invitations_invited_by` FOREIGN KEY (`invited_by`) REFERENCES `users` (`id`) ON DELETE CASCADE;
ALTER TABLE `unit_assignments` ADD CONSTRAINT `fk_unit_assignments_user_id` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;
ALTER TABLE `unit_assignments` ADD CONSTRAINT `fk_unit_assignments_unit_id` FOREIGN KEY (`unit_id`) REFERENCES `units` (`id`) ON DELETE CASCADE;
ALTER TABLE `unit_assignments` ADD CONSTRAINT `fk_unit_assignments_site_id` FOREIGN KEY (`site_id`) REFERENCES `sites` (`id`) ON DELETE CASCADE;
ALTER TABLE `unit_assignments` ADD CONSTRAINT `fk_unit_assignments_assigned_by` FOREIGN KEY (`assigned_by`) REFERENCES `users` (`id`) ON DELETE CASCADE;