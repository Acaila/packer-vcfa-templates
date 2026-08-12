# Packer VCFA Templates

Packer templates for building vSphere images that can be published to a content library and consumed by VMware Cloud Foundation Automation.

The repository is organized so each image has its own build directory and matching example config. The current templates build Windows Server 2025 and Ubuntu Server 2604 images, publish them as OVF content, and leave guest customization to VCFA so hostname and IP metadata can be applied during deployment.

## Repository Layout

```text
packer-vcfa-templates/
  builds/
    windows-server-2025/
      windows-server-2025.pkr.hcl
      variables.pkr.hcl
      autounattend.xml.pkrtpl
      example.pkrvars.hcl
      scripts/
    ubuntu-server-2604/
      ubuntu-server-2604.pkr.hcl
      variables.pkr.hcl
      example.pkrvars.hcl
      http/
      scripts/
  config/
    windows-server-2025.auto.pkrvars.example.hcl
    ubuntu-server-2604.auto.pkrvars.example.hcl
  docs/
    windows-server-2025.md
    ubuntu-server-2604.md
```

Additional images can follow the same pattern:

```text
builds/<image-name>/
  <image-name>.pkr.hcl
  variables.pkr.hcl
  example.pkrvars.hcl
  scripts/
config/
  <image-name>.auto.pkrvars.example.hcl
```

## Quick Start

Clone the repository:

```bash
mkdir -p ~/packer
cd ~/packer
git clone git@github.com:Acaila/packer-vcfa-templates.git
cd packer-vcfa-templates
```

Install the required tooling:

- Packer: <https://developer.hashicorp.com/packer/install>
- Packer vSphere plugin: declared in each template and installed with `packer init`
- ISO creation utility: install `xorriso` from your operating system package repositories

Confirm the local tools:

```bash
packer version
xorriso -version
```

Create a local config from the example for the image you want to build:

```bash
cp config/windows-server-2025.auto.pkrvars.example.hcl config/windows-server-2025.auto.pkrvars.local.hcl
chmod 600 config/windows-server-2025.auto.pkrvars.local.hcl
```

For Ubuntu Server 2604, use:

```bash
cp config/ubuntu-server-2604.auto.pkrvars.example.hcl config/ubuntu-server-2604.auto.pkrvars.local.hcl
chmod 600 config/ubuntu-server-2604.auto.pkrvars.local.hcl
```

Edit `config/windows-server-2025.auto.pkrvars.local.hcl` and set the required vSphere and image values:

- `vcenter_server`
- `vcenter_username`
- `vcenter_password`
- `datacenter`
- `cluster`
- `datastore`
- `port_group`
- `windows_iso_path`
- `vmware_tools_iso_path`
- `windows_administrator_password`
- `output_content_library`
- `output_item_name`

Validate the build:

```bash
cd builds/windows-server-2025
packer init .
packer fmt -check .
packer validate -var-file=../../config/windows-server-2025.auto.pkrvars.local.hcl .
```

Run the build:

```bash
packer build -var-file=../../config/windows-server-2025.auto.pkrvars.local.hcl .
```

The Windows Server 2025 build creates a temporary VM, performs an unattended install, installs VMware Tools, enables WinRM, runs cleanup, shuts the VM down without Sysprep, and publishes the powered-off result into the configured content library as OVF content. VCFA runs Sysprep during deployment so its allocated hostname and IP settings are applied by guest customization.

For the full Windows Server 2025 walkthrough, including config details, verification steps, and troubleshooting, see [Windows Server 2025 Guide](docs/windows-server-2025.md).

For the Ubuntu Server 2604 workflow, see [Ubuntu Server 2604 Guide](docs/ubuntu-server-2604.md).
