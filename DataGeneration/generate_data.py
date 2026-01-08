import csv
import random
import os
from datetime import date, timedelta
from faker import Faker

fake = Faker('en_US') 

ROOM_COUNT = 8000          # Вимога: > 5 000
TENANT_COUNT = 20000       # База орендарів
START_DATE = date(2020, 1, 1)
END_DATE = date(2025, 12, 31)

OUTPUT_DIR = 'DataGeneration/data_output'
os.makedirs(OUTPUT_DIR, exist_ok=True)

print(f"Starting data generation...")
print(f"Output directory: {os.path.abspath(OUTPUT_DIR)}")

# RoomTypes
print("--- Generating RoomTypes ---")
room_types = [
    (1, 'Standard Office', 25.00),
    (2, 'Open Space Office', 20.00),
    (3, 'Warehouse', 10.00),
    (4, 'Retail Space', 40.00),
    (5, 'Conference Hall', 35.00)
]

with open(f'{OUTPUT_DIR}/RoomTypes.csv', 'w', newline='', encoding='utf-8') as f:
    writer = csv.writer(f)
    writer.writerows(room_types)

# --- 2. Rooms ---
print(f"Generating {ROOM_COUNT} Rooms")
rooms_data = [] # Зберігаємо в пам'яті для генерації договорів
with open(f'{OUTPUT_DIR}/Rooms.csv', 'w', newline='', encoding='utf-8') as f:
    writer = csv.writer(f)
    for i in range(1, ROOM_COUNT + 1):
        rt = random.choice(room_types)
        # Логічний номер: Floor-Room (e.g., "12-05")
        floor = random.randint(1, 20)
        num = random.randint(1, 50)
        room_number = f"{floor}-{num:02d}"
        
        # Площа залежить від типу
        area = random.randint(20, 100) if rt[0] != 3 else random.randint(100, 1000)
        
        # ID, TypeID, Number, Area
        writer.writerow([i, rt[0], room_number, f"{area:.2f}"])
        rooms_data.append({'id': i, 'price': rt[2], 'area': area})

# --- 3. Tenants ---
print(f"--- Generating {TENANT_COUNT} Tenants ---")
tenant_ids = list(range(1, TENANT_COUNT + 1))
with open(f'{OUTPUT_DIR}/Tenants.csv', 'w', newline='', encoding='utf-8') as f:
    writer = csv.writer(f)
    for i in tenant_ids:
        # Унікальний телефон через лічильник, щоб було швидко і надійно
        # Format: +15550000001
        phone = f"+1555{i:07d}" 
        name = fake.name()
        # ID, Name, Phone
        writer.writerow([i, name, phone])

# --- 4. Pacts, Bills, Payments (Core Logic) ---
print("Generating History (Pacts, Bills, Payments)")

pact_id_counter = 1
bill_id_counter = 1
payment_id_counter = 1

f_pacts = open(f'{OUTPUT_DIR}/Pacts.csv', 'w', newline='', encoding='utf-8')
f_bills = open(f'{OUTPUT_DIR}/Bills.csv', 'w', newline='', encoding='utf-8')
f_payms = open(f'{OUTPUT_DIR}/Payments.csv', 'w', newline='', encoding='utf-8')

w_pacts = csv.writer(f_pacts)
w_bills = csv.writer(f_bills)
w_payms = csv.writer(f_payms)

total_pacts = 0
total_facts = 0

for room in rooms_data:
    curr_date = START_DATE
    
    # Генеруємо ланцюжок оренд для кожної кімнати з 2020 по 2025
    while curr_date < END_DATE:
        # 10% шанс, що кімната постоїть порожньою 1-3 тижні
        if random.random() < 0.1:
            curr_date += timedelta(days=random.randint(7, 21))
            if curr_date >= END_DATE: break

        # Тривалість договору (від 1 до 5 місяців)
        months_duration = random.randint(1, 5)
        pact_end_date = curr_date + timedelta(days=months_duration*30)
        
        # Обрізаємо, якщо вийшли за межі 2025
        is_active = False
        if pact_end_date > END_DATE:
            pact_end_date = END_DATE
            # Останній договір може бути "активним" (NULL EndDate)
            if random.random() < 0.3: 
                is_active = True
        
        # Вибираємо випадкового орендаря
        t_id = random.choice(tenant_ids)
        contract_num = f"CN-{curr_date.year}-{pact_id_counter}"
        
        # Запис договору: ID, RoomID, TenantID, ContractNum, Start, End
        # Якщо активний, пишемо NULL (порожній рядок для CSV)
        end_date_str = '' if is_active else pact_end_date
        w_pacts.writerow([pact_id_counter, room['id'], t_id, contract_num, curr_date, end_date_str])
        
        total_pacts += 1
        
        # --- ГЕНЕРАЦІЯ РАХУНКІВ (BILLS) ---
        # Рахунок виставляється щомісяця
        bill_date = curr_date
        # Якщо договір активний (NULL), генеруємо рахунки тільки до сьогодні (EndDate константи)
        limit_date = pact_end_date 
        
        monthly_amount = room['area'] * room['price']
        
        while bill_date < limit_date:
            # ID, PactID, Date, Amount
            w_bills.writerow([bill_id_counter, pact_id_counter, bill_date, f"{monthly_amount:.2f}"])
            
            # --- ГЕНЕРАЦІЯ ПЛАТЕЖІВ (PAYMENTS) ---
            # Платять зазвичай через 2-10 днів після рахунку
            # 95% ймовірність оплати (5% боржників)
            if random.random() < 0.95:
                pay_date = bill_date + timedelta(days=random.randint(0, 10))
                
                # Перевірка: чи не вийшли ми за межі реальності (якщо генеруємо майбутнє)
                # Але у нас END_DATE фіксована, тому ок.
                
                # 10% шанс часткової оплати
                pay_amount = monthly_amount
                if random.random() < 0.1:
                    pay_amount = monthly_amount * random.uniform(0.5, 0.9)
                
                w_payms.writerow([payment_id_counter, pact_id_counter, pay_date, f"{pay_amount:.2f}"])
                payment_id_counter += 1
                total_facts += 1 # Рахуємо платежі як факти

            bill_id_counter += 1
            total_facts += 1 # Рахуємо рахунки як факти
            
            # Наступний місяць
            bill_date += timedelta(days=30)
            
        pact_id_counter += 1
        curr_date = pact_end_date # Наступний цикл починається після цього

f_pacts.close()
f_bills.close()
f_payms.close()

print(f"Statistics:")
print(f"- Rooms: {ROOM_COUNT}")
print(f"- Tenants: {TENANT_COUNT}")
print(f"- Pacts (Operations): {total_pacts} (Requirement: >100k)")
print(f"- Fact Records (Bills + Payments): {total_facts} (Requirement: >500k)")
print(f"Files saved in {OUTPUT_DIR}")