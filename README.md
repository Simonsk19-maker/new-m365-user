<div align="center">

# 👤 New Microsoft 365 User (+ matching AD command)

**Create a new Microsoft 365 user with PowerShell — then get the matching `New-ADUser` command handed to you, ready to run on a domain controller.**

<img src="https://img.shields.io/badge/PowerShell-5391FE?style=flat&logo=powershell&logoColor=white" alt="PowerShell" />
<img src="https://img.shields.io/badge/Microsoft%20365-D83B01?style=flat&logo=microsoftoffice&logoColor=white" alt="Microsoft 365" />
<img src="https://img.shields.io/badge/Active%20Directory-0078D6?style=flat&logo=windows&logoColor=white" alt="Active Directory" />
<img src="https://img.shields.io/badge/Use-Authorised%20admin%20only-important?style=flat" alt="Authorised admin only" />

</div>

---

Onboarding a new starter? This script creates their **Microsoft 365 (Entra ID)** account for you, then builds the **matching on-prem Active Directory command** so the two accounts line up — same name, login, job title and department. One job, both accounts. 🙂

It's built to be **safe and clear**: it shows you the details and **asks you to confirm before it creates anything**, sets a strong temporary password the user must change at first sign-in, and saves the AD command to a file you copy to your DC.

---

## ✨ What it does

1. **Connects** to Microsoft 365 (Microsoft Graph).
2. **Asks** for the new person's details (or you pass them in).
3. **Confirms** with you before creating anything.
4. **Creates** the cloud user — with an optional licence.
5. **Builds the matching `New-ADUser` command** and:
   - prints it on screen, and
   - **saves it to a `.ps1` file** you can copy to a domain controller and run.

---

## 📦 Requirements

- **Microsoft Graph PowerShell SDK:**
  ```powershell
  Install-Module Microsoft.Graph -Scope CurrentUser
  ```
- An account allowed to create users in your tenant.
- For the AD step: run the saved command on a **DC** (or a PC with **RSAT / the ActiveDirectory module**) that can reach your domain.

---

## ▶️ How to use

**Interactive (it asks you the questions):**
```powershell
powershell -ExecutionPolicy Bypass -File .\New-M365User.ps1
```

**Or pass details straight in:**
```powershell
.\New-M365User.ps1 -FirstName Jane -LastName Doe `
    -UserPrincipalName jane.doe@yourcompany.co.uk `
    -JobTitle "Accounts" -Department "Finance" `
    -LicenseSkuPartNumber "O365_BUSINESS_PREMIUM" `
    -ADOrganizationalUnit "OU=Staff,DC=yourcompany,DC=local"
```

> 💡 To see the licence names in your tenant:
> ```powershell
> Get-MgSubscribedSku | Select SkuPartNumber
> ```

---

## 🔁 Which comes first — M365 or AD?

- If you **sync on-prem AD *up* to Microsoft 365** (Entra Connect), you'd normally create the user in **AD first** and let it sync up.
- This tool suits **cloud-first** setups, or where you want to create both explicitly.
- **Use the order that fits your environment — don't create duplicates.** The AD command is saved for you to review and run when ready.

---

## 🔐 Safe by design

- **Confirms before creating** — nothing happens until you say yes.
- **Strong temporary password**, force-changed at first sign-in.
- The AD command **prompts for the AD password** rather than storing one.
- **For authorised administrative use** on tenants and domains you manage.

---

<div align="center">

### ⭐ Found this useful?
A quick **star** helps other IT folk find it too. 🙏
Part of [Simon's free IT tools](https://github.com/Simonsk19-maker) · [smashitit.co.uk](https://smashitit.co.uk)

</div>
