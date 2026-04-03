import re
import sys
import os

class SchemaGenerator:
    def __init__(self, blueprint_content):
        self.blueprint_content = blueprint_content
        self.tables = {}
        self.refs = []
        self.enums = {}

    def parse(self):
        # Remove comments
        content = re.sub(r'//.*', '', self.blueprint_content)
        content = re.sub(r'/\*.*?\*/', '', content, flags=re.DOTALL)

        # Parse Enums (optional)
        enum_matches = re.finditer(r'enum\s+([a-zA-Z0-9_]+)\s*\{([^}]*)\}', content, re.IGNORECASE)
        for match in enum_matches:
            name = match.group(1)
            values = [v.strip().strip("'").strip('"') for v in match.group(2).split(',') if v.strip()]
            self.enums[name] = values

        # Parse Tables
        table_matches = re.finditer(r'Table\s+([a-zA-Z0-9_]+)\s*\{([^}]*)\}', content, re.IGNORECASE)
        for match in table_matches:
            table_name = match.group(1)
            body = match.group(2)
            columns = []
            
            # Parse columns inside table
            for line in body.strip().split('\n'):
                line = line.strip()
                if not line:
                    continue
                
                # Column pattern: name type [options]
                col_match = re.match(r'^([a-zA-Z0-9_]+)\s+([a-zA-Z0-9_(), ]+)\s*(?:\[([^\]]*)\])?', line)
                if col_match:
                    name = col_match.group(1)
                    dtype = col_match.group(2)
                    options_str = col_match.group(3) or ""
                    
                    options = {}
                    if options_str:
                        # Simple split for options like primary key, not null
                        # But some options have values: default: now()
                        opt_parts = [p.strip() for p in options_str.split(',')]
                        for opt in opt_parts:
                            if ':' in opt:
                                k, v = opt.split(':', 1)
                                options[k.strip().lower()] = v.strip()
                            else:
                                options[opt.lower()] = True
                    
                    columns.append({
                        'name': name,
                        'type': dtype,
                        'options': options
                    })
            
            self.tables[table_name] = columns

        # Parse Refs (standalone)
        ref_matches = re.finditer(r'Ref:\s*([a-zA-Z0-9_]+)\.([a-zA-Z0-9_]+)\s*([><-])\s*([a-zA-Z0-9_]+)\.([a-zA-Z0-9_]+)\s*(?:\[([^\]]*)\])?', content, re.IGNORECASE)
        for match in ref_matches:
            self.refs.append({
                'from_table': match.group(1),
                'from_col': match.group(2),
                'op': match.group(3),
                'to_table': match.group(4),
                'to_col': match.group(5),
                'options': match.group(6)
            })

    def generate_sql(self):
        sql_lines = []
        
        # 1. Create Tables
        for table_name, columns in self.tables.items():
            sql_lines.append(f"CREATE TABLE `{table_name}` (")
            col_defs = []
            pk_cols = []
            
            for col in columns:
                line = f"  `{col['name']}` {self._map_type(col['type'], col['options'])}"
                
                if col['options'].get('primary key'):
                    pk_cols.append(col['name'])
                
                if col['options'].get('not null'):
                    line += " NOT NULL"
                
                if col['options'].get('increment'):
                    line += " AUTO_INCREMENT"
                
                if col['options'].get('unique'):
                    line += " UNIQUE"
                
                if 'default' in col['options']:
                    default_val = col['options']['default']
                    if default_val.lower() == 'true': line += " DEFAULT 1"
                    elif default_val.lower() == 'false': line += " DEFAULT 0"
                    elif default_val.startswith('`') and default_val.endswith('`'):
                        line += f" DEFAULT {default_val.strip('`')}"
                    else:
                        line += f" DEFAULT {default_val}"
                
                col_defs.append(line)
            
            if pk_cols:
                col_defs.append(f"  PRIMARY KEY (`{'`, `'.join(pk_cols)}`)")
                
            sql_lines.append(",\n".join(col_defs))
            sql_lines.append(");\n")

        # 2. Add Foreign Keys (Alter Table)
        for ref in self.refs:
            # DBML ops: > (many-to-one), < (one-to-many), - (one-to-one)
            # In SQL, the child table (many) has the FK.
            if ref['op'] == '>': # Child > Parent
                child_table, child_col = ref['from_table'], ref['from_col']
                parent_table, parent_col = ref['to_table'], ref['to_col']
            elif ref['op'] == '<': # Parent < Child
                child_table, child_col = ref['to_table'], ref['to_col']
                parent_table, parent_col = ref['from_table'], ref['from_col']
            else: # - One-to-one (either side could work, but usually from_table has the FK)
                child_table, child_col = ref['from_table'], ref['from_col']
                parent_table, parent_col = ref['to_table'], ref['to_col']

            alter_cmd = f"ALTER TABLE `{child_table}` ADD CONSTRAINT `fk_{child_table}_{child_col}` FOREIGN KEY (`{child_col}`) REFERENCES `{parent_table}` (`{parent_col}`)"
            
            if ref['options']:
                opts = ref['options'].lower()
                if 'delete: cascade' in opts:
                    alter_cmd += " ON DELETE CASCADE"
                elif 'delete: set null' in opts:
                    alter_cmd += " ON DELETE SET NULL"
            
            sql_lines.append(alter_cmd + ";")

        return "\n".join(sql_lines)

    def _map_type(self, dtype, options):
        orig_dtype = dtype.split('(')[0].strip().lower()
        
        if orig_dtype in self.enums:
            values = ", ".join([f"'{v}'" for v in self.enums[orig_dtype]])
            return f"ENUM({values})"
            
        dtype_lower = dtype.lower()
        if dtype_lower == 'boolean': return 'TINYINT(1)'
        if dtype_lower in ['int', 'integer']: return 'INT'
        if dtype_lower == 'varchar': return 'VARCHAR(255)'
        if dtype_lower == 'timestamp': return 'TIMESTAMP'
        if dtype_lower == 'datetime': return 'DATETIME'
        
        return dtype.upper()

def main():
    if len(sys.argv) < 2:
        print("Usage: python erd_to_sql_generator.py <input_blueprint> [output_sql]")
        return

    input_file = sys.argv[1]
    output_file = sys.argv[2] if len(sys.argv) > 2 else "output.sql"

    if not os.path.exists(input_file):
        print(f"Error: {input_file} not found.")
        return

    with open(input_file, 'r') as f:
        content = f.read()

    generator = SchemaGenerator(content)
    generator.parse()
    sql = generator.generate_sql()

    with open(output_file, 'w') as f:
        f.write(sql)
    
    print(f"Successfully converted {input_file} to {output_file}")

if __name__ == "__main__":
    main()
